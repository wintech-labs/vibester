/// Número inteiro como se escreve em português: '1.349'.
///
/// Sem abreviação ("1,3 mil") de propósito: contador de perfil e número de
/// avaliações são informação exata vinda da API.
String formatCount(int value) =>
    value.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => '.');
