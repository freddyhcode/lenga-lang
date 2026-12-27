import std/os
import std/strutils
import ./lenga/version
import ./lenga/errors
import ./lenga/tokens
import ./lenga/lexer
import ./lenga/ast
import ./lenga/parser
import ./lenga/builtins
import ./lenga/eval
import ./repl/repl

const HelpText* = """
Uso:
  lenga                        Inicia el REPL
  lenga archivo.len            Ejecuta un archivo
  lenga archivo.len --tokens   Muestra los tokens del archivo
  lenga archivo.len --ast      Muestra el AST en forma prefija
  lenga archivo.len --check    Comprueba la sintaxis sin ejecutar
  lenga -e "código"            Ejecuta código directamente
  lenga --help                 Muestra esta ayuda
  lenga --version              Muestra la versión
"""

# Muestra los datos del proyecto: versión, compilación, autoría y descripción
proc printVersion*() =
  echo LengaName, " Versión ", LengaVersion, " [", hostOS, ": ", hostCPU, "]"
  echo "Compilado: ", CompileDate
  echo "Copyright (c) 2026 ", LengaAuthor
  echo ""
  echo LengaDescription

# Muestra la versión y la ayuda de las opciones del CLI
proc printHelp*() =
  printVersion()
  echo ""
  echo HelpText.strip()

# Tokeniza, parsea y evalúa código fuente en un entorno dado
proc executeSource*(source: string, env: Env): Lval =
  return evalProgram(parseProgram(lexer.tokenize(source)), env)

# Imprime los tokens del código fuente, sin el token de fin de archivo
proc printTokens*(source: string) =
  for token in lexer.tokenize(source):
    if token.kind == tkEOF:
      break
    echo token

# Imprime el AST de cada expresión en forma prefija
proc printAst*(source: string) =
  for expression in parseProgram(lexer.tokenize(source)):
    echo astRepr(expression)

# Comprueba que el código fuente tokeniza y parsea sin errores
proc checkSource*(source: string) =
  discard parseProgram(lexer.tokenize(source))

# Ejecuta la interfaz de línea de comandos y devuelve el código de salida
proc runCli*(args: openArray[string]): int =
  if args.len == 0:
    runRepl()
    return 0

  var file = ""
  var code = ""
  var hasFile = false
  var hasCode = false
  var mode = "run"
  var i = 0

  while i < args.len:
    let arg = args[i]
    case arg
    of "--help", "-h":
      printHelp()
      return 0
    of "--version", "-v":
      printVersion()
      return 0
    of "--tokens":
      mode = "tokens"
    of "--ast":
      mode = "ast"
    of "--check":
      mode = "check"
    of "-e", "--eval":
      if i + 1 >= args.len:
        stderr.writeLine("Error: falta el código después de " & arg)
        return 1
      i += 1
      code = args[i]
      hasCode = true
    else:
      if arg.startsWith("-"):
        stderr.writeLine("Error: opción desconocida: " & arg)
        return 1
      if hasFile:
        stderr.writeLine("Error: solo se puede indicar un archivo")
        return 1
      file = arg
      hasFile = true
    i += 1

  if not hasFile and not hasCode:
    stderr.writeLine("Error: falta un archivo o código con -e")
    return 1
  if hasFile and hasCode:
    stderr.writeLine("Error: usa un archivo o -e, no ambos")
    return 1

  try:
    var source = ""
    if hasCode:
      source = code
    else:
      if not fileExists(file):
        raise newLengaError("no se encontró el archivo: '" & file & "'")
      source = readFile(file)

    case mode
    of "tokens":
      printTokens(source)
    of "ast":
      printAst(source)
    of "check":
      checkSource(source)
      echo "Sintaxis válida."
    else:
      discard executeSource(source, createGlobalEnv())
    return 0
  except LengaError as error:
    stderr.writeLine(formatError(error))
    return 1
