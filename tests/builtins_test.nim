import std/unittest
import std/os
import ../src/lenga/ast
import ../src/lenga/env
import ../src/lenga/errors
import ../src/lenga/builtins

proc call(name: string, args: varargs[Lval]): Lval =
  var items: seq[Lval] = @[]
  for arg in args:
    items.add(arg)
  return callBuiltin(name, items)

proc listOf(values: varargs[Lval]): Lval =
  var items: seq[Lval] = @[]
  for value in values:
    items.add(value)
  return callBuiltin("list", items)

suite "builtins":
  test "suma números y concatena strings":
    check call("+", newInt(2), newInt(3)).iVal == 5
    check call("+", newInt(2), newFloat(0.5)).fVal == 2.5
    check call("+", newStr("Hola, "), newStr("Lenga")).sVal == "Hola, Lenga"

  test "resta, multiplica, divide y calcula el resto":
    check call("-", newInt(10), newInt(4)).iVal == 6
    check call("-", newInt(5)).iVal == -5
    check call("*", newInt(6), newInt(7)).iVal == 42
    check call("/", newInt(7), newInt(2)).iVal == 3
    check call("/", newFloat(7.0), newInt(2)).fVal == 3.5
    check call("%", newInt(10), newInt(3)).iVal == 1

  test "falla al dividir por cero o con tipos incorrectos":
    expect LengaError:
      discard call("/", newInt(1), newInt(0))
    expect LengaError:
      discard call("+", newInt(1), newStr("dos"))
    expect LengaError:
      discard call("+", newInt(1))

  test "compara números, strings y listas":
    check call("==", newInt(2), newFloat(2.0)).bVal == true
    check call("==", newStr("a"), newStr("a")).bVal == true
    check call("!=", newStr("a"), newStr("b")).bVal == true
    check call("==", listOf(newInt(1), newStr("a")), listOf(newInt(1), newStr("a"))).bVal == true
    check call("==", listOf(newInt(1)), listOf(newInt(2))).bVal == false
    check call("<", newInt(2), newInt(3)).bVal == true
    check call(">=", newStr("b"), newStr("a")).bVal == true

  test "niega booleanos":
    check call("not", newBool(true)).bVal == false
    check call("!", newBool(false)).bVal == true
    expect LengaError:
      discard call("not", newInt(1))

  test "construye listas y consulta su largo":
    let empty = listOf()
    check call("is_empty", empty).bVal == true
    check call("len", empty).iVal == 0

    let numbers = listOf(newInt(1), newInt(2), newInt(3))
    check call("len", numbers).iVal == 3
    check call("is_empty", numbers).bVal == false

  test "first y rest no modifican la lista original":
    let empty = listOf()
    check call("first", empty).kind == lkNil
    check call("len", call("rest", empty)).iVal == 0

    let numbers = listOf(newInt(1), newInt(2), newInt(3))
    check call("first", numbers).iVal == 1
    check repr(call("rest", numbers)) == "[2, 3]"
    check repr(numbers) == "[1, 2, 3]"

  test "push y prepend retornan listas nuevas":
    let numbers = listOf(newInt(1), newInt(2))
    check repr(call("push", numbers, newInt(3))) == "[1, 2, 3]"
    check repr(call("prepend", newInt(0), numbers)) == "[0, 1, 2]"
    check repr(numbers) == "[1, 2]"

  test "strlen, tostr y print":
    check call("strlen", newStr("Lenga")).iVal == 5
    check call("tostr", newInt(42)).sVal == "42"
    check call("print", newStr("Hola"), newInt(3)).kind == lkNil

  test "writefile y readfile hacen roundtrip":
    let path = getTempDir() / "lenga_builtins_test.txt"
    discard call("writefile", newStr(path), newStr("contenido"))
    check call("readfile", newStr(path)).sVal == "contenido"
    removeFile(path)

  test "toint y tofloat convierten strings":
    check call("toint", newStr("42")).iVal == 42
    check call("toint", newStr("-7")).iVal == -7
    check call("tofloat", newStr("3.5")).fVal == 3.5
    check call("tofloat", newStr("2")).fVal == 2.0
    check call("tofloat", newStr("-0.25")).fVal == -0.25
    expect LengaError:
      discard call("toint", newStr("abc"))
    expect LengaError:
      discard call("tofloat", newStr("abc"))
    expect LengaError:
      discard call("toint", newInt(42))

  test "input valida sus argumentos":
    expect LengaError:
      discard call("input")
    expect LengaError:
      discard call("input", newInt(1))

  test "el entorno global define las funciones integradas":
    let global = createGlobalEnv()
    let plus = get(global, "+")
    check plus.kind == lkBuiltin
    check plus.builtinName == "+"
    check get(global, "print").kind == lkBuiltin
