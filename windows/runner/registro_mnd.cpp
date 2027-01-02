#include "registro_mnd.h"

#include <windows.h>
#include <shlobj.h>

#include <string>

#include "resource.h"

namespace {

constexpr wchar_t kProgId[] = L"FabricaDoMultiverso.mnd";
constexpr wchar_t kClasses[] = L"Software\\Classes\\";

// Lê um valor de texto; vazio se não existir.
std::wstring Ler(const std::wstring& chave, const wchar_t* nome) {
  const std::wstring caminho = kClasses + chave;
  DWORD bytes = 0;
  if (::RegGetValueW(HKEY_CURRENT_USER, caminho.c_str(), nome, RRF_RT_REG_SZ,
                     nullptr, nullptr, &bytes) != ERROR_SUCCESS ||
      bytes < sizeof(wchar_t)) {
    return std::wstring();
  }
  std::wstring texto(bytes / sizeof(wchar_t), L'\0');
  if (::RegGetValueW(HKEY_CURRENT_USER, caminho.c_str(), nome, RRF_RT_REG_SZ,
                     nullptr, &texto[0], &bytes) != ERROR_SUCCESS) {
    return std::wstring();
  }
  return std::wstring(texto.c_str());  // sem o terminador nulo
}

// Grava só se for diferente. Retorna true se alterou o registro.
bool Gravar(const std::wstring& chave, const wchar_t* nome,
            const std::wstring& valor) {
  if (Ler(chave, nome) == valor) {
    return false;
  }
  const std::wstring caminho = kClasses + chave;
  const DWORD bytes =
      static_cast<DWORD>((valor.size() + 1) * sizeof(wchar_t));
  return ::RegSetKeyValueW(HKEY_CURRENT_USER, caminho.c_str(), nome, REG_SZ,
                           valor.c_str(), bytes) == ERROR_SUCCESS;
}

}  // namespace

void RegistrarArquivosMnd() {
  std::wstring executavel(32768, L'\0');
  const DWORD tamanho = ::GetModuleFileNameW(
      nullptr, &executavel[0], static_cast<DWORD>(executavel.size()));
  if (tamanho == 0 || tamanho >= executavel.size()) {
    return;
  }
  executavel.resize(tamanho);

  const std::wstring prog_id(kProgId);
  bool mudou = false;
  mudou |= Gravar(prog_id, nullptr, L"Mutants and Multiverse Document");
  mudou |= Gravar(prog_id + L"\\DefaultIcon", nullptr,
                  L"\"" + executavel + L"\",-" + std::to_wstring(IDI_MND_ICON));
  mudou |= Gravar(prog_id + L"\\shell\\open\\command", nullptr,
                  L"\"" + executavel + L"\" \"%1\"");
  mudou |= Gravar(L".mnd", L"Content Type", L"application/x-mnd");

  // Aparece em "Abrir com" mesmo que outro programa já use a extensão
  const std::wstring caminho = std::wstring(kClasses) + L".mnd\\OpenWithProgids";
  ::RegSetKeyValueW(HKEY_CURRENT_USER, caminho.c_str(), kProgId, REG_NONE,
                    nullptr, 0);
  if (Ler(L".mnd", nullptr).empty()) {
    mudou |= Gravar(L".mnd", nullptr, prog_id);
  }

  if (mudou) {
    ::SHChangeNotify(SHCNE_ASSOCCHANGED, SHCNF_IDLIST, nullptr, nullptr);
  }
}
