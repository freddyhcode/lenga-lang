import std/unittest
import std/os
import std/osproc
import std/strutils
import std/times

let root = parentDir(parentDir(currentSourcePath()))
let binPath = when defined(windows): root / "bin" / "lenga.exe" else: root / "bin" / "lenga"
let sourcePath = root / "src" / "lenga.nim"
let calculatorPath = root / "examples" / "calculadora.len"

# Normaliza los saltos de línea para comparar salidas en cualquier sistema
proc normalize(output: string): string =
  return output.replace("\r\n", "\n")

# Comprueba que el binario existe y está más nuevo que todo src/**/*.nim
proc ensureBinary() =
  var needsBuild = not fileExists(binPath)
  if not needsBuild:
    let binTime = getLastModificationTime(binPath)
    for path in walkDirRec(root / "src"):
      if path.endsWith(".nim") and binTime < getLastModificationTime(path):
        needsBuild = true
        break

  if needsBuild:
    let command = "nim c -d:release --hints:off --out:" & quoteShell(binPath) & " " & quoteShell(sourcePath)
    let built = execCmdEx(command, options = {poStdErrToStdOut, poUsePath})
    if built.exitCode != 0:
      raise newException(IOError, "no se pudo compilar el binario:\n" & built.output)

# Ejecuta el binario con argumentos y entrada estándar opcional
proc runLenga(args: openArray[string], input = ""): tuple[output: string, exitCode: int] =
  var command = quoteShell(binPath)
  for arg in args:
    command.add(" " & quoteShell(arg))
  let res = execCmdEx(command, options = {poStdErrToStdOut, poUsePath}, input = input)
  return (normalize(res.output), res.exitCode)

suite "acceptance":
  test "el binario compila y responde --version y --help":
    ensureBinary()
    let version = runLenga(["--version"])
    check version.exitCode == 0
    check version.output.contains("lenga Versión 0.1.0-dev [")
    check version.output.contains("Compilado: ")
    check version.output.contains("Copyright (c) 2026 freddyhcode")
    check version.output.contains("lenguaje funcional e inmutable escrito en Nim")

    let help = runLenga(["--help"])
    check help.exitCode == 0
    check help.output.contains("lenga Versión 0.1.0-dev [")
    check help.output.contains("Copyright (c) 2026 freddyhcode")
    check help.output.contains("Uso:")
    check help.output.contains("lenga archivo.len")

  test "la calculadora suma, divide, rechaza opciones y maneja fin de entrada":
    let suma = runLenga([calculatorPath], "1\n6\n7\n0\n")
    check suma.exitCode == 0
    check suma.output.contains("--- Calculadora Lenga ---")
    check suma.output.contains("0) Salir")
    check suma.output.contains("Resultado: 13.0")
    check suma.output.contains("Hasta luego.")

    let dividir = runLenga([calculatorPath], "4\n6\n0\n0\n")
    check dividir.exitCode == 0
    check dividir.output.contains("Resultado: no se puede dividir entre 0")

    let desconocida = runLenga([calculatorPath], "9\n1\n2\n0\n")
    check desconocida.exitCode == 0
    check desconocida.output.contains("Resultado: operación desconocida")

    let incompleta = runLenga([calculatorPath], "1\n6\n")
    check incompleta.exitCode == 0
    check incompleta.output.contains("Entrada incompleta.")

    let fin = runLenga([calculatorPath], "")
    check fin.exitCode == 0
    check fin.output.contains("Hasta luego.")

  test "flags del cli con archivo y con -e":
    let ast = runLenga([calculatorPath, "--ast"])
    check ast.exitCode == 0
    check ast.output.contains("(fn mostrarMenu")

    let tokens = runLenga([calculatorPath, "--tokens"])
    check tokens.exitCode == 0
    check tokens.output.contains("Token(kind: tkLParen")

    let checkOk = runLenga([calculatorPath, "--check"])
    check checkOk.exitCode == 0
    check checkOk.output == "Sintaxis válida.\n"

    let directo = runLenga(["-e", "(print (2 + 3))"])
    check directo.exitCode == 0
    check directo.output == "5\n"

    let directoAst = runLenga(["-e", "(10 + 5 * 2)", "--ast"])
    check directoAst.exitCode == 0
    check directoAst.output == "(+ 10 (* 5 2))\n"

    let directoCheck = runLenga(["-e", "(print (2 + 3))", "--check"])
    check directoCheck.exitCode == 0
    check directoCheck.output == "Sintaxis válida.\n"

  test "errores del cli devuelven código 1 por stderr":
    let desconocida = runLenga(["--no-existe"])
    check desconocida.exitCode == 1
    check desconocida.output.contains("opción desconocida")

    let sinArchivo = runLenga(["no_existe_12345.len"])
    check sinArchivo.exitCode == 1
    check sinArchivo.output.contains("no se encontró el archivo")

    let sinCodigo = runLenga(["-e"])
    check sinCodigo.exitCode == 1
    check sinCodigo.output.contains("falta el código")

    let ambos = runLenga([calculatorPath, "-e", "(print 1)"])
    check ambos.exitCode == 1
    check ambos.output.contains("no ambos")

    let sintaxis = runLenga(["-e", "(1 +"])
    check sintaxis.exitCode == 1
    check sintaxis.output.contains("Error en linea")

    let ejecucion = runLenga(["-e", "(print x)"])
    check ejecucion.exitCode == 1
    check ejecucion.output.contains("definido")

  test "repl usa un solo prompt, continúa líneas y conserva el entorno":
    let sesion = runLenga([], "(let x: 6)\n(x * 7)\n(do\n  (let a: 10)\n  (a + 5))\n(print \"Hola, \" \"Lenga\")\n(exit)\n")
    check sesion.exitCode == 0
    check sesion.output.contains("Lenga 0.1.0-dev — escribe (exit) o pulsa Ctrl+C para salir")
    check sesion.output.contains("lenga> 6\n")
    check sesion.output.contains("lenga> 42\n")
    check sesion.output.contains("lenga> lenga> lenga> 15\n")
    check sesion.output.contains("Hola, Lenga\n")
    check not sesion.output.contains("... ")

  test "repl reporta errores sin terminar la sesión":
    let sesion = runLenga([], "(print \"sin cerrar)\n(1 + 2)\n(exit)\n")
    check sesion.exitCode == 0
    check sesion.output.contains("Error en linea")
    check sesion.output.contains("lenga> 3\n")
