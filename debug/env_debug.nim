import ../src/lenga/ast
import ../src/lenga/env

proc debugEnv*() =
  let global = newEnv()
  define(global, "x", newInt(10))

  let inner = child(global)
  define(inner, "x", newInt(20))
  define(inner, "y", newStr("hola"))

  echo "Debug env:"
  echo ""

  for name in ["x", "y"]:
    let globalValue = lookup(global, name)
    let innerValue = lookup(inner, name)
    echo name, " -> global: ", (if globalValue == nil: "nil" else: $globalValue), " | inner: ", (if innerValue == nil: "nil" else: $innerValue)