import ../src/lenga/tokens

proc debugTokens*() =
  echo "Debug tokens:"
  echo ""

  let sample = @[
    Token(kind: tkLParen, value: "(", line: 1, column: 1),
    Token(kind: tkLet, value: "let", line: 1, column: 2),
    Token(kind: tkSymbol, value: "x", line: 1, column: 6),
    Token(kind: tkColon, value: ":", line: 1, column: 7),
    Token(kind: tkInt, value: "42", line: 1, column: 9),
    Token(kind: tkRParen, value: ")", line: 1, column: 11)
  ]

  for token in sample:
    echo token