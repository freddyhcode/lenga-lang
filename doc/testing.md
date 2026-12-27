```console
$ nimble test
      Info: using C:\nim-2.2.10\bin\nim.exe for compilation
  Executing task test in C:\Users\frodd\Desktop\lenga\lenga-lang\lenga.nimble

[Suite] tokens
  [OK] construye un token con todos sus campos
  [OK] $ de un token muestra tipo, valor y posición
  [OK] $ de un TokenKind usa el nombre del enum
  [OK] los tokens de palabras clave son distintos entre sí

[Suite] lexer
  [OK] tokeniza un let completo
  [OK] distingue enteros y flotantes
  [OK] lee strings con escapes
  [OK] reconoce operadores de uno y dos caracteres
  [OK] clasifica palabras clave y booleanos
  [OK] salta comentarios y espacios
  [OK] lleva línea y columna
  [OK] error por string sin cerrar
  [OK] error por escape inválido
  [OK] error por carácter inesperado
  [OK] error por '=' solo

[Suite] ast
  [OK] crea valores simples con su tipo
  [OK] guarda la posición del código fuente
  [OK] $ muestra strings sin comillas y repr con comillas
  [OK] repr escapa caracteres especiales
  [OK] imprime listas con corchetes y elementos
  [OK] imprime lambdas y builtins

[Suite] parser
  [OK] parsea valores simples
  [OK] normaliza listas literales a (list ...)
  [OK] parsea llamadas
  [OK] respeta la precedencia de operadores
  [OK] parsea operadores prefijos y unarios
  [OK] parsea let simple y estructurado
  [OK] parsea fn con nombre, anónima y de varias expresiones
  [OK] parsea if con y sin rama falsa
  [OK] parsea do, for y match
  [OK] parsea un programa con varias expresiones
  [OK] error por paréntesis sin cerrar
  [OK] error por let sin dos puntos
  [OK] error por if con demasiadas ramas
  [OK] error por parámetro duplicado
  [OK] error por lista sin coma
  [OK] error por match sin cláusulas
  [OK] error por do vacío

[Suite] env
  [OK] define y get en el entorno global
  [OK] lookup devuelve nil si no existe
  [OK] get falla si el símbolo no existe
  [OK] child ve los bindings del padre
  [OK] child puede sombrear sin tocar al padre
  [OK] no se puede redefinir en el mismo entorno

[Suite] builtins
  [OK] suma números y concatena strings
  [OK] resta, multiplica, divide y calcula el resto
  [OK] falla al dividir por cero o con tipos incorrectos
  [OK] compara números, strings y listas
  [OK] niega booleanos
  [OK] construye listas y consulta su largo
  [OK] first y rest no modifican la lista original
  [OK] push y prepend retornan listas nuevas
Hola3
  [OK] strlen, tostr y print
  [OK] writefile y readfile hacen roundtrip
  [OK] toint y tofloat convierten strings
  [OK] input valida sus argumentos
  [OK] el entorno global define las funciones integradas

[Suite] eval
  [OK] evalúa literales y símbolos
  [OK] evalúa llamadas aritméticas con precedencia
  [OK] evalúa comparaciones y booleanos
  [OK] evalúa strings y listas literales
  [OK] let simple define en el entorno y devuelve el valor
  [OK] evalúa un programa de varias expresiones y devuelve la última
Resultado: 42
  [OK] print devuelve nil
  [OK] error por símbolo no definido
  [OK] error al llamar a un valor que no es función
  [OK] error al redefinir en el mismo scope
  [OK] fn anónima se evalúa y se llama
  [OK] fn con nombre define y permite recursión
  [OK] closures capturan el entorno donde nacen
  [OK] parámetros y locales no escapan de la función
  [OK] fn con varias expresiones devuelve la última
  [OK] do evalúa en orden y tiene scope propio
  [OK] let estructurado evalúa bindings en orden
  [OK] if elige una sola rama y exige condición bool
  [OK] errores de funciones
  [OK] && y || cortocircuitan y exigen bool
  [OK] match elige la primera cláusula que coincide
  [OK] for recorre la lista y devuelve nil
  [OK] map y filter devuelven listas nuevas
  [OK] errores de map y filter

[Suite] repl
  [OK] reconoce expresiones completas
  [OK] detecta paréntesis y corchetes abiertos
  [OK] ignora paréntesis dentro de strings y comentarios
  [OK] un cierre de más se considera completo para que el parser reporte el error
  [OK] un string sin cerrar se considera completo para que el lexer reporte el error

[Suite] cli
  [OK] executeSource evalúa código
  [OK] executeSource propaga errores de Lenga
lenga Versión 0.1.0-dev [windows: amd64]
Compilado: 2026-12-27
Copyright (c) 2026 freddyhcode

Un pequeño lenguaje funcional e inmutable escrito en Nim.

Uso:
  lenga                        Inicia el REPL
  lenga archivo.len            Ejecuta un archivo
  lenga archivo.len --tokens   Muestra los tokens del archivo
  lenga archivo.len --ast      Muestra el AST en forma prefija
  lenga archivo.len --check    Comprueba la sintaxis sin ejecutar
  lenga -e "código"            Ejecuta código directamente
  lenga --help                 Muestra esta ayuda
  lenga --version              Muestra la versión
lenga Versión 0.1.0-dev [windows: amd64]
Compilado: 2026-12-27
Copyright (c) 2026 freddyhcode

Un pequeño lenguaje funcional e inmutable escrito en Nim.
  [OK] runCli muestra ayuda y versión sin error
Error: opción desconocida: --no-existe
Error: falta el código después de -e
Error: solo se puede indicar un archivo
Error: falta un archivo o código con -e
Error: usa un archivo o -e, no ambos
  [OK] runCli rechaza opciones desconocidas o argumentos faltantes
Error: no se encontró el archivo: 'no_existe_12345.len'
  [OK] runCli devuelve 1 si el archivo no existe
hola
(let x 2)
(+ x 3)
Sintaxis válida.
Token(kind: tkLParen, value: "(", line: 1, column: 1)
Token(kind: tkInt, value: "1", line: 1, column: 2)
Token(kind: tkOperator, value: "+", line: 1, column: 4)
Token(kind: tkInt, value: "2", line: 1, column: 6)
Token(kind: tkRParen, value: ")", line: 1, column: 7)
Error en linea 1, columna 5: expresión inesperada: fin de archivo
  [OK] runCli ejecuta código con -e en todos los modos
desde archivo
Sintaxis válida.
(print "desde archivo")
Token(kind: tkLParen, value: "(", line: 1, column: 1)
Token(kind: tkSymbol, value: "print", line: 1, column: 2)
Token(kind: tkString, value: "desde archivo", line: 1, column: 8)
Token(kind: tkRParen, value: ")", line: 1, column: 23)
  [OK] runCli ejecuta un archivo .len

[Suite] acceptance
  [OK] el binario compila y responde --version y --help
  [OK] la calculadora suma, divide, rechaza opciones y maneja fin de entrada
  [OK] flags del cli con archivo y con -e
  [OK] errores del cli devuelven código 1 por stderr
  [OK] repl usa un solo prompt, continúa líneas y conserva el entorno
  [OK] repl reporta errores sin terminar la sesión
```
