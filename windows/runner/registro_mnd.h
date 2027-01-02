#ifndef RUNNER_REGISTRO_MND_H_
#define RUNNER_REGISTRO_MND_H_

// Associa os arquivos .mnd a este executável para o usuário atual
// (HKEY_CURRENT_USER, sem exigir administrador). O aplicativo não tem
// instalador: a associação é conferida a cada abertura e só é gravada de novo
// se mudou, por exemplo quando a pasta do programa foi movida.
void RegistrarArquivosMnd();

#endif  // RUNNER_REGISTRO_MND_H_
