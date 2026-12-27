# Tests

Lenga usa `std/unittest` de Nim, sin dependencias externas. Hay un archivo
`tests/<modulo>_test.nim` por módulo y un `exec` por archivo en la tarea `test`
de `lenga.nimble`.

## Cómo ejecutar

```bash
nimble test
nimble debug
```

Un solo módulo:

```bash
nim c -r --hints:off tests/eval_test.nim
```

## Suites

| Suite | Archivo | Qué cubre | Tests |
| --- | --- | --- | ---: |
| `tokens` | `tests/token_test.nim` | Construcción y representación de tokens | 4 |
| `lexer` | `tests/lexer_test.nim` | Tokenización, escapes, operadores, comentarios y errores con línea/columna | 11 |
| `ast` | `tests/ast_test.nim` | Valores (`int`, `float`, `string`, `bool`, `nil`, listas, funciones) y su `repr` | 6 |
| `parser` | `tests/parser_test.nim` | Gramática completa, precedencia, `let`, `fn`, `if`, `match`, `for` y errores | 17 |
| `env` | `tests/env_test.nim` | Scopes, shadowing, redefinición y búsqueda en padres | 6 |
| `builtins` | `tests/builtins_test.nim` | Aritmética, comparaciones, listas, strings, archivos, `input`, `toint`/`tofloat` y `print` | 13 |
| `eval` | `tests/eval_test.nim` | Evaluación, `let`, funciones, closures, `do`, `if`, `match`, `for`, `&&`/`||`, `map`/`filter` y errores | 24 |
| `repl` | `tests/repl_test.nim` | Detección de expresiones completas (paréntesis, corchetes, strings y comentarios) | 5 |
| `cli` | `tests/cli_test.nim` | `executeSource`, `runCli`, ayuda, versión, `-e`, archivos y códigos de salida | 7 |
| **Total** | | | **93** |

## Salida real de consola

Así se ve `nimble test` (se muestra un extracto real; los mensajes sueltos como
`hola`, `Sintaxis válida.` o `Error: ...` son salidas que algunos tests de
`cli` y `builtins` imprimen a propósito al comprobar el CLI y `print`):

```console
$ nimble test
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
  ...
[Suite] builtins
  ...
  [OK] toint y tofloat convierten strings
  [OK] input valida sus argumentos
  [OK] el entorno global define las funciones integradas

[Suite] eval
  ...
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
  ...
  [OK] runCli ejecuta código con -e en todos los modos
  [OK] runCli ejecuta un archivo .len
```

Resultado: **93 tests `[OK]`**, 0 fallos, sin warnings.

## Ver también

- [Gramática y semántica](grammar.md)
- [README](../README.md)
