import ../src/lenga/ast
import ../src/lenga/builtins

proc call(name: string, args: varargs[Lval]): Lval =
  var items: seq[Lval] = @[]
  for arg in args:
    items.add(arg)
  return callBuiltin(name, items)

proc debugBuiltins*() =
  echo "Debug builtins:"
  echo ""

  echo "(+ 2 3) -> ", call("+", newInt(2), newInt(3))
  echo "(+ \"Hola, \" \"Lenga\") -> ", call("+", newStr("Hola, "), newStr("Lenga"))
  echo "(/ 7 2) -> ", call("/", newInt(7), newInt(2))
  echo "(/ 7.0 2) -> ", call("/", newFloat(7.0), newInt(2))
  echo "(strlen \"Lenga\") -> ", call("strlen", newStr("Lenga"))
  echo "(tostr 42) -> ", call("tostr", newInt(42))
  echo "(toint \"42\") -> ", call("toint", newStr("42"))
  echo "(tofloat \"3.5\") -> ", call("tofloat", newStr("3.5"))

  let numbers = call("list", newInt(1), newInt(2), newInt(3))
  echo "(len [1, 2, 3]) -> ", call("len", numbers)
  echo "(push [1, 2, 3] 4) -> ", repr(call("push", numbers, newInt(4)))
  echo "(rest [1, 2, 3]) -> ", repr(call("rest", numbers))
