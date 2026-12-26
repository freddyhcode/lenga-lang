import ../src/lenga/ast

proc debugAst*() =
  let sample = [
    newNil(),
    newBool(true),
    newInt(42),
    newFloat(3.14),
    newStr("Hola\nLenga"),
    newSymbol("x"),
    newList([newInt(1), newInt(2), newInt(3)]),
    newList([newStr("a"), newStr("b")])
  ]

  echo "Debug ast:"
  echo ""

  for value in sample:
    echo typeName(value), " | $: ", $value, " | repr: ", repr(value)
