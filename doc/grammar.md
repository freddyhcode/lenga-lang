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

## Notas de sintaxis

- Los operadores infijos se escriben dentro de paréntesis.
- `if` admite dos o tres expresiones: condición, rama verdadera y rama falsa
  opcional.
- Las cláusulas de `match` van entre corchetes con `:`; `else` es el caso por
  defecto.
- `let` simple es `(let nombre: expr)`; `let` estructurado es
  `(let [a: expr, ...] cuerpo...)`.
- Un `fn` con nombre define la función en el scope actual; sin nombre es anónima.
- `for` necesita al menos una expresión de cuerpo.
- Las listas literales se normalizan a llamadas `(list ...)`.

## Semántica

### Evaluación

- Todo es una expresión y produce un valor; un programa devuelve el valor de su
  última expresión.
- Un símbolo se busca en el entorno actual y luego en sus padres; si no existe,
  es error.
- Una lista `(f a b)` evalúa `f` y los argumentos de izquierda a derecha; el
  resultado de `f` debe ser una función.

### `let`

- `(let nombre: expr)` evalúa `expr`, define `nombre` en el scope actual y
  devuelve el valor.
- `(let [a: expr, b: expr] cuerpo...)` crea un scope hijo, evalúa y define los
  bindings en orden (cada uno ve a los anteriores) y evalúa el cuerpo en ese
  mismo scope, devolviendo la última expresión.
- Redefinir un nombre en el mismo scope es error; sombrear el de un scope padre
  está permitido.

### `fn`

- `(fn nombre (params) cuerpo...)` define la función en el scope actual y la
  devuelve; `(fn (params) cuerpo...)` solo la devuelve.
- Las funciones capturan su entorno léxico por referencia (closures) y tienen
  aridad fija: llamarlas con otra cantidad de argumentos es error.
- Al llamar, cada parámetro se define en un scope hijo de la closure y el cuerpo
  se evalúa en orden; la función devuelve la última expresión.

### `do`

- Evalúa sus expresiones en orden dentro de un scope hijo y devuelve la última.

### `if`

- La condición debe ser `bool` estricto.
- Solo se evalúa la rama elegida. Sin rama falsa devuelve `nil`.

### `match`

- Evalúa el valor y luego los patrones en orden, comparándolos con igualdad
  estructural (`==`).
- Solo se evalúa el resultado de la primera cláusula que coincide.
- `else` coincide siempre. Si ninguna cláusula coincide, devuelve `nil`.

### `for`

- Itera sobre una lista; en cada iteración crea un scope hijo con el binding
  inmutable de la variable y evalúa el cuerpo (una o más expresiones).
- Devuelve siempre `nil`; lo definido en cada iteración no escapa.

### Operadores

- `&&`/`and` y `||`/`or` exigen operandos `bool` y cortocircuitan: el operando
  derecho solo se evalúa si hace falta.
- `not`/`!` exige `bool` y lo niega.
- `+` suma números (`int` con `int` da `int`; si hay `float`, da `float`) o
  concatena dos strings.
- `-` y `*` operan sobre números; `-` unario niega un número.
- `/` es división entera cuando ambos operandos son `int` y flotante si hay un
  `float`; dividir por cero es error.
- `%` es el resto entre dos enteros.
- `<`, `<=`, `>`, `>=` comparan dos números o dos strings.
- `==` y `!=` comparan estructuralmente; `int` y `float` se comparan por su
  valor numérico y las listas elemento a elemento.
