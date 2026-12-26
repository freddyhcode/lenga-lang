import ../src/lenga/lexer
import ../src/lenga/parser
import ../src/lenga/ast

proc debugParser*() =
  let source = "(let x: (a + b * c))"
  echo "Debug parser:"
  echo "  source: ", source
  echo ""

  for expr in parseProgram(tokenize(source)):
    echo astRepr(expr)
