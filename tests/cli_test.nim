import std/unittest
import std/os
import ../src/lenga/errors
import ../src/lenga/ast
import ../src/lenga/builtins
import ../src/cli

suite "cli":
  test "executeSource evalúa código":
    check executeSource("(1 + 2)", createGlobalEnv()).iVal == 3
    check executeSource("(let x: 6) (x * 7)", createGlobalEnv()).iVal == 42

  test "executeSource propaga errores de Lenga":
    expect LengaError:
      discard executeSource("(1 +", createGlobalEnv())

  test "runCli muestra ayuda y versión sin error":
    check runCli(["--help"]) == 0
    check runCli(["--version"]) == 0

  test "runCli rechaza opciones desconocidas o argumentos faltantes":
    check runCli(["--no-existe"]) == 1
    check runCli(["-e"]) == 1
    check runCli(["a.len", "b.len"]) == 1
    check runCli(["--tokens"]) == 1
    check runCli(["a.len", "-e", "(1 + 2)"]) == 1

  test "runCli devuelve 1 si el archivo no existe":
    check runCli(["no_existe_12345.len"]) == 1

  test "runCli ejecuta código con -e en todos los modos":
    check runCli(["-e", "(print \"hola\")"]) == 0
    check runCli(["-e", "(let x: 2) (x + 3)", "--ast"]) == 0
    check runCli(["-e", "(1 + 2)", "--check"]) == 0
    check runCli(["-e", "(1 + 2)", "--tokens"]) == 0
    check runCli(["-e", "(1 +", "--check"]) == 1

  test "runCli ejecuta un archivo .len":
    let path = getTempDir() / "lenga_cli_test.len"
    writeFile(path, "(print \"desde archivo\")")
    check runCli([path]) == 0
    check runCli([path, "--check"]) == 0
    check runCli(["--ast", path]) == 0
    check runCli([path, "--tokens"]) == 0
    removeFile(path)
