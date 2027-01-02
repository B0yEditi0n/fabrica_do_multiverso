import 'package:material_ui/material_ui.dart';

const int _purplePrimaryValue = 0xFF9C27B0;
const MaterialColor purpleSwatch = MaterialColor(
  _purplePrimaryValue,
  <int, Color>{
    50: Color(0xFFF3E5F5),
    100: Color(0xFFE1BEE7),
    200: Color(0xFFCE93D8),
    300: Color(0xFFBA68C8),
    400: Color(0xFFAB47BC),
    500: Color(_purplePrimaryValue),
    600: Color(0xFF8E24AA),
    700: Color(0xFF7B1FA2),
    800: Color(0xFF6A1B9A),
    900: Color(0xFF4A148C),
  },
);

ThemeData temaPadrao() => _montarTema(Brightness.dark);

// Tema branco, escolhido em Configurações
ThemeData temaBranco() => _montarTema(Brightness.light);

ThemeData _montarTema(Brightness brilho){
  final bool escuro = brilho == Brightness.dark;
  return (ThemeData(
        fontFamily: 'Roboto',
        primaryColorLight: const Color.fromARGB(255, 89, 15, 216),
        primaryColorDark: const Color.fromARGB(255, 152, 97, 248),
        brightness: brilho,
        primarySwatch: escuro ? purpleSwatch : null,
        colorScheme: escuro ? null : ColorScheme.fromSeed(
          seedColor: purpleSwatch,
          primary: purpleSwatch.shade700,
          surface: Colors.white,
          // Cinzas neutros: os tons gerados pela semente são rosados
          surfaceContainerLowest: Colors.white,
          surfaceContainerLow: const Color(0xFFF7F7F8),
          surfaceContainer: const Color(0xFFF3F3F5),
          surfaceContainerHigh: const Color(0xFFFAFAFB),
          surfaceContainerHighest: const Color(0xFFE8E8EB),
        ),
        secondaryHeaderColor: escuro ? const Color.fromARGB(255, 53, 53, 53) : null,
        visualDensity: VisualDensity.adaptivePlatformDensity,
        // Área de toque mínima de 48px em qualquer plataforma
        materialTapTargetSize: MaterialTapTargetSize.padded,

        // Botões maiores para uso com o dedo (texto centralizado por padrão)
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            minimumSize: const Size(120, 52),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(160, 56),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
        ),
        iconButtonTheme: IconButtonThemeData(
          style: IconButton.styleFrom(
            minimumSize: const Size(52, 52),
            iconSize: 28,
          ),
        ),
        // Diálogos usam quase toda a largura em celulares (padrão: 40 de margem)
        dialogTheme: const DialogThemeData(
          insetPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          sizeConstraints: BoxConstraints.tightFor(width: 64, height: 64),
          iconSize: 30,
        ),

        drawerTheme: const DrawerThemeData(          
          //box: Color.fromARGB(255, 89, 15, 216),
          //backgroundColor: 
          surfaceTintColor: Color.fromARGB(255, 89, 15, 216),
        ),

        dropdownMenuTheme: DropdownMenuThemeData(
          //inputDecorationTheme:
          menuStyle: const MenuStyle(
//            backgroundColor: Color.fromARGB(255, 89, 15, 216),
            //surfaceTintColor: purpleSwatch,
          ),
          inputDecorationTheme: const InputDecorationTheme(
            fillColor: Colors.white,
          ),
          textStyle: TextStyle(
            color: escuro ? Colors.white : Colors.black87
          )
        ),

        // temas de texto
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
          contentPadding: EdgeInsets.all(8),
        ),
        textTheme: TextTheme(
          titleLarge: TextStyle(
            color: escuro ? const Color.fromARGB(255, 109, 46, 46) : Colors.black87,
            fontFamily: 'Impact',
            fontSize: 20,
          ),

          //bodyText2: TextStyle(color: Colors.grey),
        ),

      ));
}