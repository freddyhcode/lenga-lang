# Gramática de Lenga

Notación EBNF: `'x'` es un terminal literal, `X?` es opcional, `X*` es cero o
más, `X+` es uno o más y `|` separa alternativas.

## Léxico

```ebnf
IDENT   ::= ('a'..'z' | 'A'..'Z' | '_') ('a'..'z' | 'A'..'Z' | '0'..'9' | '_')*
INT     ::= ('0'..'9')+
FLOAT   ::= ('0'..'9')+ '.' ('0'..'9')+
BOOL    ::= 'true' | 'false'
STRING  ::= '"' (ESCAPE | ~('"' | '\n'))* '"'
ESCAPE  ::= '\n' | '\t' | '\r' | '\\' | '\"'
COMMENT ::= ';' ~('\n')*
```

Palabras reservadas: `let`, `fn`, `do`, `if`, `match`, `for`, `in`, `and`,
`or`, `not`, `else`, `true`, `false`, `nil`.

Operadores: `+`, `-`, `*`, `/`, `%`, `==`, `!=`, `<`, `<=`, `>`, `>=`, `&&`,
`||`, `!`.

Delimitadores: `(`, `)`, `[`, `]`, `:`, `,`.

Se ignoran espacios, tabs, retornos de carro, saltos de línea y comentarios.

## Sintaxis

```ebnf
Program     ::= Expr* EOF
Expr        ::= Atom
              | ListLiteral
              | UnaryExpr
              | InfixExpr
              | FnExpr
              | DoExpr
              | LetExpr
              | IfExpr
              | MatchExpr
              | ForExpr
              | CallExpr
Atom        ::= INT | FLOAT | BOOL | STRING | IDENT | 'nil'
ListLiteral ::= '[' (Expr (',' Expr)*)? ']'
CallExpr    ::= '(' Expr+ ')'
InfixExpr   ::= '(' Expr OPERATOR Expr ')'
UnaryExpr   ::= '(' ('!' | 'not' | '-') Expr ')'
FnExpr      ::= '(' 'fn' IDENT? '(' (IDENT (',' IDENT)*)? ')' Expr+ ')'
DoExpr      ::= '(' 'do' Expr+ ')'
LetExpr     ::= '(' 'let' (IDENT ':' Expr | '[' (IDENT ':' Expr (',' IDENT ':' Expr)*)? ']' Expr+) ')'
IfExpr      ::= '(' 'if' Expr Expr Expr? ')'
MatchExpr   ::= '(' 'match' Expr ('[' (Expr | 'else') ':' Expr ']')+ ')'
ForExpr     ::= '(' 'for' '[' IDENT 'in' Expr ']' Expr+ ')'
OPERATOR    ::= '+' | '-' | '*' | '/' | '%' | '==' | '!=' | '<' | '>' | '<=' | '>=' | 'and' | '&&' | 'or' | '||'
EOF         ::= <fin de archivo>
```

## Precedencia de operadores

De mayor a menor:

1. Unario: `!`, `not`, `-`
2. Multiplicativo: `*`, `/`, `%`
3. Aditivo: `+`, `-`
4. Comparación: `==`, `!=`, `<`, `<=`, `>`, `>=`
5. Conjunción: `&&`, `and`
6. Disyunción: `||`, `or`

Ejemplo: `(a + b * c)` se interpreta como `(a + (b * c))` y el parser lo
normaliza a la forma prefija `(+ a (* b c))`.

## Notas

- Los operadores infijos se escriben dentro de paréntesis.
- `if` admite dos o tres expresiones: condición, rama verdadera y rama falsa
  opcional.
- Las cláusulas de `match` van entre corchetes con `:`; `else` es el caso por
  defecto.
- `let` simple es `(let nombre: expr)`; `let` estructurado es
  `(let [a: expr, ...] cuerpo...)`.
- Un `fn` con nombre define la función en el scope actual; sin nombre es anónima.
- `for` necesita al menos una expresión de cuerpo.
