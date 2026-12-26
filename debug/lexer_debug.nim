import ../src/lenga/lexer

proc debugLexer*() =
  let source = "(let x: 42)"
  echo "Debug lexer:"
  echo "  source: ", source
  echo ""

  for token in tokenize(source):
    echo token
