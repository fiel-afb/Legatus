'From Legatus'!
'Description Legatus, núcleo: qualquer linguagem como cidadã da imagem. Método com fonte em outra linguagem mora num objeto (NativeMethod), roda num motor por um canal (fork, pipe, timeout, ambiente limpo, UTF-8, JSON) e responde um objeto (NativeResponse). Compilar, testes inline, sanitizers, registro de runners; C compilado em biblioteca e chamado dentro da imagem pelo FFI (NativeFunction). Nenhum runner aqui: cada linguagem é um pacote (Legatus-Python, Legatus-C...). Descende da família Tubo do autor.'!
!provides: 'Legatus' 1 4!
!requires: 'OSProcess' 1 37 nil!
!requires: 'UniWire' 1 0 nil!
SystemOrganization addCategory: #'Legatus'!


!classDefinition: #NativeSource category: #'Legatus'!
Object subclass: #NativeSource
	instanceVariableNames: 'language sourceCode metadata'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Legatus'!
!classDefinition: 'NativeSource class' category: #'Legatus'!
NativeSource class
	instanceVariableNames: ''!

!NativeSource commentStamp: '<historical>' prior: 0!
Texto-fonte em outra linguagem: C, Rust, Python, SQL, Nix. Sem tradução.
language (Symbol: #c, #rust) + sourceCode + metadata (Dictionary: flags, dependências)
O fonte é o conteúdo; Smalltalk é o endereço.

De onde — esta sessão; sem ancestral Tubo
Assume — nada
Não provado — metadata: nenhum runner lê
Ver — README § Lineage!

!NativeSource class methodsFor: 'instance creation'!
language: aSymbol source: aString
	"Create a source in the given language (#c, #rust, #sql...) holding the given text."
	^self new setLanguage: aSymbol source: aString! !

!NativeSource class methodsFor: 'instance creation'!
c: aString
	"Shortcut: create a source written in C."
	^self language: #c source: aString! !

!NativeSource class methodsFor: 'instance creation'!
rust: aString
	"Shortcut: create a source written in Rust."
	^self language: #rust source: aString! !

!NativeSource methodsFor: 'initialization'!
setLanguage: aSymbol source: aString
	"Fill me in. Used only when I am created."
	language := aSymbol.
	sourceCode := aString! !

!NativeSource methodsFor: 'accessing'!
language
	"Answer the language of my text, as a Symbol: #c, #rust, #asm..."
	^language! !

!NativeSource methodsFor: 'accessing'!
sourceCode
	"Answer my text, exactly as it was written."
	^sourceCode! !

!NativeSource methodsFor: 'accessing'!
metadata
	"Answer my notes (compiler flags, dependencies...). The Dictionary is created the first time it is asked for."
	^metadata ifNil: [metadata := Dictionary new]! !

!NativeSource methodsFor: 'accessing'!
metadataAt: aKey put: aValue
	"Write one note about me, for example: metadataAt: #flags put: '-lm'."
	^self metadata at: aKey put: aValue! !

!NativeSource methodsFor: 'accessing'!
lineCount
	"Answer how many lines my text has. No text counts as zero lines."
	^sourceCode ifNil: [0] ifNotNil: [:text | text lineCount]! !

!NativeSource methodsFor: 'accessing'!
browseSource
	"Answer the text to show when someone wants to read me. It is my text, untouched."
	^sourceCode! !

!NativeSource methodsFor: 'testing'!
isC
	"Answer whether my text is C."
	^language = #c! !

!NativeSource methodsFor: 'testing'!
isRust
	"Answer whether my text is Rust."
	^language = #rust! !

!NativeSource methodsFor: 'testing'!
isAsm
	"Answer whether my text is assembly."
	^language = #asm! !

!NativeSource methodsFor: 'printing'!
printOn: aStream
	"Show me in one line, for example: NativeSource(c, 12 lines)."
	aStream
		nextPutAll: 'NativeSource(';
		nextPutAll: language asString;
		nextPutAll: ', ';
		print: self lineCount;
		nextPutAll: ' lines)'! !

!classDefinition: #NativeMethod category: #'Legatus'!
Object subclass: #NativeMethod
	instanceVariableNames: 'selector ownerClass source compiledBytes status lastError testCode sanitizers'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Legatus'!
!classDefinition: 'NativeMethod class' category: #'Legatus'!
NativeMethod class
	instanceVariableNames: ''!

!NativeMethod commentStamp: '<historical>' prior: 0!
Método com corpo em outra linguagem: selector + ownerClass + NativeSource. Fora do dicionário de métodos da classe.
Trabalho externo → NativeRunner da linguagem (NativeRunner forLanguage:); sem runner → lastError
status — #source; #compiled (compiledBytes); #error (lastError); #tested; #testFailed
testCode — checks na mesma linguagem; compileAndTest: fonte + testes → programa → roda
sanitizers — true em #c e #rust; compileDebug força
execute / executeWith: → NativeResponse

De onde — primeiro NativeMethod desta sessão (compile, testes, sanitizers) → shell saiu para os runners na fusão com a família Tubo
Assume — runner da linguagem no registry
Não provado — harness de teste só em C; Rust com sanitizer (nightly) nunca rodou; #tested e #testFailed só com gcc no Linux
Ver — README § Usage, § Verification!

!NativeMethod class methodsFor: 'instance creation'!
selector: aSymbol class: aClass source: aNativeSource
	"Create a method with this name, belonging to this class, with this source."
	^self new setSelector: aSymbol class: aClass source: aNativeSource! !

!NativeMethod class methodsFor: 'instance creation'!
selector: aSymbol class: aClass language: aLanguageSymbol code: aString
	"Shortcut: create the method and its source in one step, from the language and the text."
	^self
		selector: aSymbol
		class: aClass
		source: (NativeSource language: aLanguageSymbol source: aString)! !

!NativeMethod class methodsFor: 'instance creation'!
selector: aSymbol class: aClass language: aLanguageSymbol code: aString test: aTestString
	"Shortcut: create the method with its source and its tests in one step.
	The tests are text in the same language as the source (assert lines in C)."
	^(self selector: aSymbol class: aClass language: aLanguageSymbol code: aString)
		testCode: aTestString;
		yourself! !

!NativeMethod class methodsFor: 'instance creation'!
selector: aSymbol class: aClass language: aLanguageSymbol code: aString test: aTestString sanitizers: aBoolean
	"Shortcut: like the one above, and also say whether the compiler adds its memory checkers."
	^(self selector: aSymbol class: aClass language: aLanguageSymbol code: aString test: aTestString)
		sanitizers: aBoolean;
		yourself! !

!NativeMethod methodsFor: 'initialization'!
setSelector: aSymbol class: aClass source: aNativeSource
	"Fill me in. Used only when I am created. I start as text only, not compiled."
	selector := aSymbol.
	ownerClass := aClass.
	source := aNativeSource.
	status := #source! !

!NativeMethod methodsFor: 'accessing'!
selector
	"Answer my name, the message I stand for."
	^selector! !

!NativeMethod methodsFor: 'accessing'!
ownerClass
	"Answer the class I belong to. I am not installed in it; it is my address."
	^ownerClass! !

!NativeMethod methodsFor: 'accessing'!
source
	"Answer my NativeSource: the text and its language."
	^source! !

!NativeMethod methodsFor: 'accessing'!
compiledBytes
	"Answer the compiled binary as bytes, or nil if I was not compiled yet."
	^compiledBytes! !

!NativeMethod methodsFor: 'accessing'!
status
	"Answer where I am: #source (only text), #compiled, #error,
	#tested (compiled and my tests passed) or #testFailed (compiled but a test failed)."
	^status! !

!NativeMethod methodsFor: 'accessing'!
testCode
	"Answer my tests: text in the same language as my source, or nil if I have none."
	^testCode! !

!NativeMethod methodsFor: 'accessing'!
testCode: aString
	"Set my tests. In C they are assert lines, for example: assert(one() == 1);"
	testCode := aString! !

!NativeMethod methodsFor: 'accessing'!
sanitizers
	"Answer whether the compiler should add its memory checkers when it compiles me.
	If nobody said, the answer comes from my language: true for C and Rust, false for the others."
	^sanitizers ifNil: [sanitizers := self defaultSanitizers]! !

!NativeMethod methodsFor: 'accessing'!
sanitizers: aBoolean
	"Say whether the compiler should add its memory checkers when it compiles me."
	sanitizers := aBoolean! !

!NativeMethod methodsFor: 'accessing'!
defaultSanitizers
	"Answer the starting value of sanitizers for my language: true for C and Rust, false for the others."
	^self language = #c or: [self language = #rust]! !

!NativeMethod methodsFor: 'accessing'!
sanitizerFlags
	"Answer the compiler options that turn the memory checkers on for my language.
	No options for languages that have none. The Rust one only works on the nightly compiler."
	self language = #c ifTrue: [^'-fsanitize=address,undefined -g -O0'].
	self language = #rust ifTrue: [^'-C sanitizer=address'].
	^''! !

!NativeMethod methodsFor: 'accessing'!
sanitizerSuffix
	"Answer what to add to a compiler command for the memory checkers: a space and the options
	when sanitizers is true and my language has some, nothing otherwise."
	^(self sanitizers and: [self sanitizerFlags notEmpty])
		ifTrue: [' ', self sanitizerFlags]
		ifFalse: ['']! !

!NativeMethod methodsFor: 'accessing'!
sanitizerArguments
	"Answer the options of the memory checkers one by one, in an Array, the way a runner hands them
	to the compiler. An empty Array when sanitizers is false or my language has none."
	^self sanitizers
		ifTrue: [self sanitizerFlags substrings asArray]
		ifFalse: [#()]! !

!NativeMethod methodsFor: 'accessing'!
lastError
	"Answer what went wrong in the last compilation or test, or nil if nothing did."
	^lastError! !

!NativeMethod methodsFor: 'accessing'!
sourceCode
	"Answer my text, exactly as it was written."
	^source sourceCode! !

!NativeMethod methodsFor: 'accessing'!
language
	"Answer the language of my text, as a Symbol."
	^source language! !

!NativeMethod methodsFor: 'accessing'!
runner
	"Answer the runner of my language, found by reflection on the loaded runner classes, or nil if no runner handles my language."
	^NativeRunner forLanguage: self language! !

!NativeMethod methodsFor: 'testing'!
isCompiled
	"Answer whether my binary is ready. A method whose tests passed is also compiled."
	^status = #compiled or: [status = #tested]! !

!NativeMethod methodsFor: 'testing'!
hasTest
	"Answer whether I carry tests: some text, not nil and not empty."
	^testCode notNil and: [testCode notEmpty]! !

!NativeMethod methodsFor: 'testing'!
isTested
	"Answer whether I was compiled and my tests passed."
	^status = #tested! !

!NativeMethod methodsFor: 'testing'!
hasTestFailed
	"Answer whether I was compiled but my tests did not pass."
	^status = #testFailed! !

!NativeMethod methodsFor: 'testing'!
hasError
	"Answer whether the last compilation failed."
	^status = #error! !

!NativeMethod methodsFor: 'printing'!
ownerName
	"Answer the name of my class as text, or 'nil' if I have no class."
	^ownerClass ifNil: ['nil'] ifNotNil: [:aClass | aClass name asString]! !

!NativeMethod methodsFor: 'printing'!
descriptionLine
	"Answer one line that describes me, for example: MyClass>>doSomething [c, compiled]."
	^self ownerName, '>>', selector asString, ' [', self language asString, ', ', status asString, ']'! !

!NativeMethod methodsFor: 'printing'!
printOn: aStream
	"Show me in one line, for example: NativeMethod(MyClass>>doSomething [c, compiled])."
	aStream
		nextPutAll: 'NativeMethod(';
		nextPutAll: self descriptionLine;
		nextPut: $)! !

!NativeMethod methodsFor: 'compiling'!
compile
	"Turn my text into a binary, by asking the runner of my language (gcc for C, rustc for Rust).
	If it works, the binary is in compiledBytes and my status is #compiled.
	If not, my status is #error and lastError says why. Answer myself either way.
	If sanitizers is true, the runner adds the memory checkers of my language."
	| myRunner |
	compiledBytes := nil.
	lastError := nil.
	myRunner := self runner.
	(myRunner isNil or: [myRunner canCompile not]) ifTrue: [
		^self failWith: 'Compiler not configured for ', self language asString].
	^[myRunner compile: self]
		on: Error
		do: [:problem | self failWith: problem description]! !

!NativeMethod methodsFor: 'compiling'!
compileDebug
	"Compile like #compile, but always with the memory checkers, whatever sanitizers says.
	The value of sanitizers is put back afterwards. Answer myself."
	| saved |
	saved := self sanitizers.
	sanitizers := true.
	^[self compile] ensure: [sanitizers := saved]! !

!NativeMethod methodsFor: 'compiling'!
storeCompiled: aByteArray
	"A runner compiled me: keep the binary, forget the last error and mark me #compiled. Answer myself."
	compiledBytes := aByteArray.
	lastError := nil.
	status := #compiled! !

!NativeMethod methodsFor: 'compiling'!
failWith: aString
	"Mark me as failed and remember the reason. Answer myself."
	compiledBytes := nil.
	status := #error.
	lastError := aString! !

!NativeMethod methodsFor: 'testing code'!
compileAndTest
	"Compile me and then, if I carry tests, ask the runner of my language to build the test program and run it.
	If the compilation fails I stay in #error and the tests do not run.
	If every test passes my status becomes #tested. If one fails or the program crashes,
	my status becomes #testFailed and lastError holds what the program said. Answer myself either way."
	| myRunner |
	self compile.
	self isCompiled ifFalse: [^self].
	self hasTest ifFalse: [^self].
	myRunner := self runner.
	(myRunner isNil or: [myRunner canTest not]) ifTrue: [
		^self failTestWith: 'Test harness not configured for ', self language asString].
	^[myRunner test: self]
		on: Error
		do: [:problem | self failTestWith: problem description]! !

!NativeMethod methodsFor: 'testing code'!
testHarnessSource
	"Answer the text of the C test program: my source followed by a main that runs my tests
	and prints ALL TESTS PASSED when it reaches the end."
	^String streamContents: [:stream |
		stream
			nextPutAll: '#include <assert.h>'; newLine;
			nextPutAll: '#include <stdio.h>'; newLine;
			nextPutAll: '// the source code of the method'; newLine;
			nextPutAll: self sourceCode; newLine;
			nextPutAll: '// test main'; newLine;
			nextPutAll: 'int main() {'; newLine;
			nextPutAll: testCode; newLine;
			nextPutAll: 'printf("ALL TESTS PASSED\n");'; newLine;
			nextPutAll: 'return 0;'; newLine;
			nextPutAll: '}'; newLine]! !

!NativeMethod methodsFor: 'testing code'!
recordTestResponse: aNativeResponse
	"The test program ran and this is what it answered. If it printed ALL TESTS PASSED, mark me #tested.
	Otherwise mark me #testFailed with everything the program said. Answer myself."
	| output complaints |
	output := (aNativeResponse text ifNil: ['']) asString.
	complaints := (aNativeResponse errorText ifNil: ['']) asString.
	(output includesSubString: 'ALL TESTS PASSED') ifTrue: [
		lastError := nil.
		status := #tested.
		^self].
	^self failTestWith: ((complaints isEmpty and: [output isEmpty])
		ifTrue: ['The test program said nothing and did not finish']
		ifFalse: [complaints, output])! !

!NativeMethod methodsFor: 'testing code'!
failTestWith: aString
	"Mark me as compiled but with failing tests, and remember what was said. Answer myself.
	My binary stays: the compilation itself worked."
	status := #testFailed.
	lastError := aString! !

!NativeMethod methodsFor: 'executing'!
execute
	"Run my text now, with no input, through the runner of my language. Answer a NativeResponse."
	^self executeWith: nil! !

!NativeMethod methodsFor: 'executing'!
executeWith: anObject
	"Run my text now through the runner of my language and answer a NativeResponse.
	anObject, when not nil, reaches the program as JSON in the environment variable NATIVE_INPUT.
	If no runner handles my language, the response carries that as its error."
	| myRunner |
	myRunner := self runner.
	myRunner ifNil: [^NativeResponse failure: 'No runner for language ', self language printString].
	^myRunner execute: self input: anObject! !

!classDefinition: #NativeResponse category: #'Legatus'!
Object subclass: #NativeResponse
	instanceVariableNames: 'runner text errorText code raw warning printed'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Legatus'!
!classDefinition: 'NativeResponse class' category: #'Legatus'!
NativeResponse class
	instanceVariableNames: ''!

!NativeResponse commentStamp: '<historical>' prior: 0!
Resposta de um programa de fora.
text — o que escreveu; runners-célula: só o valor da última expressão
printed — runners-célula: o impresso antes do valor; nil quando não separa
errorText — nil quando deu certo
code — exit code; -N quando morto por sinal N; nil sem rodar ou tempo esgotado
raw — o resto do canal, em geral stderr
warning — aviso sem trocar a resposta: UTF-8 inválido, pasta não apagada
Lado de classe — stringFromBytes: (UTF-8 sem perder byte); normalizedJson: / readJson:; valueMarker (separa impresso de valor)

De onde — TuboResposta, família Tubo; nomes traduzidos; cada método de classe responde a uma falha vista lá
Assume — JSON para readJson:
Não provado — consertos de JSON contra motor real; só testes de unidade
Ver — README § Lineage!

!NativeResponse class methodsFor: 'instance creation'!
failure: anError
	"Answer an error response. A nil error is still an error (it never becomes a good response)."
	^self new setText: nil error: (anError ifNil: ['error with no description (nil)']) code: nil! !

!NativeResponse class methodsFor: 'instance creation'!
text: aText error: anError code: aCode
	"Answer a response with this output text, this error (nil when all went well) and this exit code."
	^self new setText: aText error: anError code: aCode! !

!NativeResponse class methodsFor: 'utf8'!
utf8Length: aByteArray at: i
	"Answer how many bytes the valid UTF-8 sequence starting at i has (2, 3 or 4), or 0 if it is not valid
	(a loose continuation byte, an overlong form, a surrogate, above U+10FFFF, or cut short)."
	| c k lo hi |
	c := aByteArray at: i.
	c < 16rC2 ifTrue: [^0].
	c <= 16rDF
		ifTrue: [k := 2. lo := 16r80. hi := 16rBF]
		ifFalse: [
			c = 16rE0
				ifTrue: [k := 3. lo := 16rA0. hi := 16rBF]
				ifFalse: [
					c = 16rED
						ifTrue: [k := 3. lo := 16r80. hi := 16r9F]
						ifFalse: [
							c <= 16rEF
								ifTrue: [k := 3. lo := 16r80. hi := 16rBF]
								ifFalse: [
									c = 16rF0
										ifTrue: [k := 4. lo := 16r90. hi := 16rBF]
										ifFalse: [
											c <= 16rF3
												ifTrue: [k := 4. lo := 16r80. hi := 16rBF]
												ifFalse: [
													c = 16rF4
														ifTrue: [k := 4. lo := 16r80. hi := 16r8F]
														ifFalse: [^0]]]]]]].
	i + k - 1 > aByteArray size ifTrue: [^0].
	((aByteArray at: i + 1) between: lo and: hi) ifFalse: [^0].
	i + 2 to: i + k - 1 do: [:j | ((aByteArray at: j) between: 16r80 and: 16rBF) ifFalse: [^0]].
	^k! !

!NativeResponse class methodsFor: 'utf8'!
stringFromBytes: aByteArray
	"Read bytes as UTF-8, tolerantly. Answer an Array with two things: the text, and how many bytes were replaced.
	Every byte that does not form valid UTF-8 becomes the character U+FFFD (nothing disappears silently).
	Valid bytes (the zero byte included) stay as they came."
	| b n i c k clean replaced |
	b := aByteArray asByteArray.
	n := b size.
	i := 1.
	clean := nil.
	replaced := 0.
	[i <= n] whileTrue: [
		c := b at: i.
		c < 128
			ifTrue: [
				clean ifNotNil: [clean nextPut: c].
				i := i + 1]
			ifFalse: [
				k := self utf8Length: b at: i.
				k = 0
					ifTrue: [
						clean ifNil: [
							clean := WriteStream on: (ByteArray new: n + 16).
							clean nextPutAll: (b copyFrom: 1 to: i - 1)].
						clean nextPutAll: #[239 191 189].
						replaced := replaced + 1.
						i := i + 1]
					ifFalse: [
						clean ifNotNil: [clean nextPutAll: (b copyFrom: i to: i + k - 1)].
						i := i + k]]].
	^{UnicodeString fromUtf8Bytes: (clean ifNil: [b] ifNotNil: [clean contents]). replaced}! !

!NativeResponse class methodsFor: 'json'!
hex4: aByteArray at: i
	"Answer the number written by the 4 base-16 digits starting at i, or nil if they are not 4 such digits."
	| v |
	i + 3 > aByteArray size ifTrue: [^nil].
	v := 0.
	i to: i + 3 do: [:j | | c d |
		c := aByteArray at: j.
		d := (c between: 48 and: 57)
			ifTrue: [c - 48]
			ifFalse: [
				(c between: 97 and: 102)
					ifTrue: [c - 87]
					ifFalse: [(c between: 65 and: 70) ifTrue: [c - 55] ifFalse: [^nil]]].
		v := v * 16 + d].
	^v! !

!NativeResponse class methodsFor: 'json'!
surrogatePair: aByteArray at: i
	"Does a pair of escaped half-characters start at i (\uD8xx-\uDBxx followed by \uDCxx-\uDFxx)?
	Answer the number of the character the pair stands for, or nil."
	| hi lo |
	i + 11 > aByteArray size ifTrue: [^nil].
	((aByteArray at: i + 1) = 117 and: [(aByteArray at: i + 6) = 92 and: [(aByteArray at: i + 7) = 117]]) ifFalse: [^nil].
	hi := self hex4: aByteArray at: i + 2.
	lo := self hex4: aByteArray at: i + 8.
	(hi notNil and: [lo notNil and: [(hi between: 16rD800 and: 16rDBFF) and: [lo between: 16rDC00 and: 16rDFFF]]]) ifFalse: [^nil].
	^16r10000 + ((hi - 16rD800) bitShift: 10) + (lo - 16rDC00)! !

!NativeResponse class methodsFor: 'json'!
normalizedJson: aText
	"Answer the JSON text with two things fixed that the JSON reader of the image gets wrong.
	Outside a quoted text, the capital E of an exponent becomes a small e (1E+17 was read as 1).
	Inside a quoted text, an escaped pair of half-characters (the way JSON writes an emoji) becomes
	the character itself (it was read as two characters). Everything else stays byte for byte."
	| b n i s c inside cp |
	b := aText asString asUtf8Bytes.
	n := b size.
	s := WriteStream on: (ByteArray new: n).
	inside := false.
	i := 1.
	[i <= n] whileTrue: [
		c := b at: i.
		inside
			ifTrue: [
				c = 92
					ifTrue: [
						cp := self surrogatePair: b at: i.
						cp
							ifNotNil: [
								s nextPutAll: (UnicodeString with: (Character codePoint: cp)) asUtf8Bytes.
								i := i + 12]
							ifNil: [
								s nextPut: c.
								i < n ifTrue: [s nextPut: (b at: i + 1)].
								i := i + 2]]
					ifFalse: [
						c = 34 ifTrue: [inside := false].
						s nextPut: c.
						i := i + 1]]
			ifFalse: [
				c = 34 ifTrue: [inside := true].
				s nextPut: (c = 69 ifTrue: [101] ifFalse: [c]).
				i := i + 1]].
	^UnicodeString fromUtf8Bytes: s contents! !

!NativeResponse class methodsFor: 'json'!
readJson: aText
	"Answer the Smalltalk objects that the JSON text describes, read by the JSON package of the image
	after normalizedJson: fixed the text. This is the single place where this package reads JSON.
	It is an Error if the JSON package is not loaded."
	| json |
	json := Smalltalk at: #Json ifAbsent: [nil].
	json ifNil: [^self error: 'readJson: needs the JSON package of the image (Feature require: ''JSON'')'].
	^json readFrom: (self normalizedJson: aText) readStream! !

!NativeResponse class methodsFor: 'cell'!
valueMarker
	"Answer the mark of the cell runners: the program prints whatever it prints, then this mark
	(the record separator character, native:value, the record separator character), then the value.
	separateValue cuts the output at the LAST mark: printed = before, text = after."
	^(String with: (Character codePoint: 30)), 'native:value', (String with: (Character codePoint: 30))! !

!NativeResponse methodsFor: 'initialization'!
setText: aText error: anError code: aCode
	"Fill me in. Used when I am created, and by a runner that corrects an error message."
	text := aText.
	errorText := anError.
	code := aCode! !

!NativeResponse methodsFor: 'accessing'!
text
	"Answer what the program wrote to its output. For the cell runners, only the value."
	^text! !

!NativeResponse methodsFor: 'accessing'!
text: aText
	"Replace my text."
	text := aText! !

!NativeResponse methodsFor: 'accessing'!
errorText
	"Answer what went wrong, or nil when all went well."
	^errorText! !

!NativeResponse methodsFor: 'accessing'!
code
	"Answer the exit code of the program: 0 when it ended well, -N when signal N killed it,
	nil when it never ran or ran out of time."
	^code! !

!NativeResponse methodsFor: 'accessing'!
raw
	"Answer whatever else the channel brought, normally what the program wrote to its error output."
	^raw! !

!NativeResponse methodsFor: 'accessing'!
raw: anObject
	"Keep whatever else the channel brought."
	raw := anObject! !

!NativeResponse methodsFor: 'accessing'!
warning
	"Answer what the channel wanted to say without changing the answer, or nil."
	^warning! !

!NativeResponse methodsFor: 'accessing'!
warning: aText
	"Add a warning. Several warnings stay together, separated by a semicolon. nil adds nothing."
	aText ifNil: [^self].
	warning := warning isNil ifTrue: [aText asString] ifFalse: [warning, '; ', aText asString]! !

!NativeResponse methodsFor: 'accessing'!
printed
	"For the cell runners: answer what the program printed (without the value). nil means the runner does not separate."
	^printed! !

!NativeResponse methodsFor: 'accessing'!
printed: aText
	"Set what the program printed."
	printed := aText! !

!NativeResponse methodsFor: 'accessing'!
runner
	"Answer the name of the runner that produced me, or nil."
	^runner! !

!NativeResponse methodsFor: 'accessing'!
runner: aName
	"Remember the name of the runner that produced me."
	runner := aName! !

!NativeResponse methodsFor: 'accessing'!
value
	"Answer my text without the line ends at its end. A text that is not a String is turned into one first. nil stays nil."
	| t i |
	t := text ifNil: [^nil].
	t isString ifFalse: [t := t asString].
	i := t size.
	[i > 0 and: [(t at: i) = Character lf or: [(t at: i) = Character cr]]] whileTrue: [i := i - 1].
	^i = t size ifTrue: [t] ifFalse: [t copyFrom: 1 to: i]! !

!NativeResponse methodsFor: 'testing'!
ok
	"Answer whether all went well: there is no error."
	^errorText isNil! !

!NativeResponse methodsFor: 'cell'!
separateValue
	"Cut my text at the last valueMarker: printed = what came before, text = what came after (the value).
	Without the mark (an error happened before the value): printed = the whole text, and text stays.
	The search is done on the UTF-8 bytes, so it works for every kind of String."
	| b m i found |
	text isString ifFalse: [^self].
	b := text asUtf8Bytes.
	m := self class valueMarker asUtf8Bytes.
	found := 0.
	i := b size - m size + 1.
	[found = 0 and: [i >= 1]] whileTrue: [
		((1 to: m size) allSatisfy: [:k | (b at: i + k - 1) = (m at: k)]) ifTrue: [found := i].
		i := i - 1].
	found = 0 ifTrue: [printed := text. ^self].
	printed := UnicodeString fromUtf8Bytes: (b copyFrom: 1 to: found - 1).
	text := UnicodeString fromUtf8Bytes: (b copyFrom: found + m size to: b size)! !

!NativeResponse methodsFor: 'printing'!
printOn: aStream
	"Show me in one line: the runner, an arrow, and the value or the error; then the warning, if any."
	aStream
		nextPutAll: (runner ifNil: ['Native']) asString;
		nextPutAll: (self ok ifTrue: [' -> '] ifFalse: [' ERROR -> ']);
		nextPutAll: (self ok ifTrue: [self value ifNil: ['(no text)']] ifFalse: [errorText]) asString.
	warning ifNotNil: [aStream nextPutAll: ' [warning: '; nextPutAll: warning asString; nextPutAll: ']']! !

!classDefinition: #NativeChannel category: #'Legatus'!
Object subclass: #NativeChannel
	instanceVariableNames: 'engine arguments timeout inputByFile sensitiveInput environment cleanEnvironment allowed program programFlag programExtension inputExtension'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Legatus'!
!classDefinition: 'NativeChannel class' category: #'Legatus'!
NativeChannel class
	instanceVariableNames: ''!

!NativeChannel commentStamp: '<historical>' prior: 0!
Programa de fora → NativeResponse.
engine (PATH ou caminho) + argumentos + timeout 60 s
send: texto → stdin UTF-8; stdout, stderr lidos; timeout → programa e filhos mortos
cleanEnvironment: → só PATH, TMPDIR, TZ, LANG/LC_ALL=C.UTF-8, HOME descartável
program:flag: → auxiliar nos dois últimos argumentos
Fork (OSProcess, Unix) — pipes; promessas valem
Fallback (Windows, sem OSProcess) — FFI → script no shell, temporários; sem timeout, sem ambiente limpo, warning em toda resposta
Nenhum dos dois → erro nomeando o pacote

De onde — CanalProcesso, família Tubo. Fallback FFI: esta sessão
Assume — OSProcess (Unix); FFI (fallback)
Não provado — macOS. Linux: Python, bash, gcc, timeout matando neto, 20 KB, UTF-8 inválido, SIGSEGV. Windows: Python, Node, cmd, sqlite3
Ver — README § Prerequisites, § Security!

!NativeChannel class methodsFor: 'instance creation'!
engine: aNameOrPath arguments: aCollection
	"Create a channel for this program (a name looked up in the PATH, or a path) with these arguments."
	^self new setEngine: aNameOrPath arguments: aCollection! !

!NativeChannel class methodsFor: 'platform'!
osProcess
	"Answer the class OSProcess of the optional OSProcess package, or nil if the package is not in the image.
	It is looked up by name so that this package loads without it."
	^Smalltalk at: #OSProcess ifAbsent: [nil]! !

!NativeChannel class methodsFor: 'platform'!
newPipe
	"Answer a new pipe of the OSProcess package (a one-way tube between the image and a program)."
	^(Smalltalk at: #OSPipe) new! !

!NativeChannel class methodsFor: 'platform'!
canFork
	"Answer whether programs can be started the full way: directly, with pipes, timeout and a clean environment.
	That needs the OSProcess package and a machine that is not Windows (there OSProcess cannot start a program)."
	^NativeMethodBridge isWindows not
		and: [(Smalltalk includesKey: #OSProcess) and: [Smalltalk includesKey: #OSPipe]]! !

!NativeChannel class methodsFor: 'paths'!
absolute: aPath
	"Answer the path made absolute. A relative path counts from the current folder of the PROCESS of the virtual
	machine (the one the program inherits), not from the folder of the image."
	| cwd |
	(aPath notEmpty and: [aPath first = $/]) ifTrue: [^aPath].
	cwd := self stringFromRaw: self osProcess thisOSProcess getCwd.
	^cwd, '/', aPath! !

!NativeChannel class methodsFor: 'paths'!
environmentVariable: aName
	"Answer the environment variable of the process of the virtual machine as text (read as UTF-8), or nil."
	| v |
	v := self osProcess thisOSProcess environmentAt: aName asSymbol.
	^v ifNotNil: [self stringFromRaw: v]! !

!NativeChannel class methodsFor: 'paths'!
deleteIn: aPath failures: aCollection
	"Delete without following links: unlink first (a file or a link goes away, the target of the link stays);
	only go down into a real folder (one whose real path is the real path of its parent plus its name).
	What could not be deleted is added to the collection."
	| fio raw names parent real |
	fio := FileIOAccessor default.
	raw := aPath asUtf8Bytes.
	"primDeleteFileNamed: answers nil when it fails; it deletes a file, a link (without following it) and an empty folder"
	([(fio primDeleteFileNamed: raw) notNil] on: Error do: [:e | false]) ifTrue: [^self].
	aPath asDirectoryEntry exists ifFalse: [
		aPath asFileEntry exists ifTrue: [aCollection add: aPath].
		^self].
	parent := aPath copyFrom: 1 to: (aPath lastIndexOf: $/) - 1.
	real := self realpath: aPath.
	(real notNil and: [real = ((self realpath: (parent isEmpty ifTrue: ['/'] ifFalse: [parent])), '/', (self rawString: (aPath copyFrom: parent size + 2 to: aPath size)))])
		ifFalse: [aCollection add: aPath, ' (a link that would not go away: not followed)'. ^self].
	names := [(aPath asDirectoryEntry children collect: [:x | x name]) asArray] on: Error do: [:e | #()].
	names do: [:n | self deleteIn: aPath, '/', n failures: aCollection].
	[fio primDeleteDirectory: raw] on: Error do: [:e | aCollection add: aPath]! !

!NativeChannel class methodsFor: 'paths'!
deleteWithoutFollowingLinks: aPath
	"Delete the folder (or file) with everything inside, never following a symbolic link: the link goes away,
	its target stays. Answer nil, or a text saying what could not be deleted (the caller puts it in a warning:
	a failed cleanup does not change the response)."
	| failures |
	aPath ifNil: [^nil].
	failures := OrderedCollection new.
	[self deleteIn: aPath failures: failures] on: Error do: [:e | failures add: aPath, ' (', e messageText asString, ')'].
	failures isEmpty ifTrue: [^nil].
	^'could not delete ', failures size printString, ': ', ((failures copyFrom: 1 to: (failures size min: 3)) inject: '' into: [:a :b | a isEmpty ifTrue: [b] ifFalse: [a, ', ', b]])! !

!NativeChannel class methodsFor: 'paths'!
write: aByteArray to: aPath
	"Write the bytes to a new file that only its owner can read and write (mode 0600)."
	aPath asFileEntry forceWriteStreamDo: [:s | s binary. s nextPutAll: aByteArray].
	[FileIOAccessor default primitiveChangeMode: aPath asUtf8Bytes mode: 8r600] on: Error do: [:e | ]! !

!NativeChannel class methodsFor: 'paths'!
temporaryDirectory: aPrefix
	"Create a new folder for one send only, inside TMPDIR (or /tmp): prefix, a dash, 32 random base-16 digits.
	It is made with mkdir (which fails if the name already exists, as a folder or as a link: nothing is ever reused)
	and only its owner can enter it (mode 0700). A TMPDIR written in UTF-8, with spaces, or relative is fine.
	Answer the path. It is an Error if the folder cannot be created. Only for the full way (canFork)."
	| base path |
	base := self environmentVariable: 'TMPDIR'.
	(base isNil or: [base isEmpty]) ifTrue: [base := '/tmp'].
	base := self absolute: base.
	[base size > 1 and: [base last = $/]] whileTrue: [base := base copyFrom: 1 to: base size - 1].
	path := (base = '/' ifTrue: [''] ifFalse: [base]), '/', aPrefix, '-', self randomHex.
	[FileIOAccessor default primCreateDirectory: path asUtf8Bytes]
		on: Error
		do: [:e | ^self error: 'could not create the temporary folder ', path, ' (does TMPDIR exist and can it be written?)'].
	[FileIOAccessor default primitiveChangeMode: path asUtf8Bytes mode: 8r700] on: Error do: [:e | ].
	^path! !

!NativeChannel class methodsFor: 'paths'!
workDirectory: aPrefix
	"Answer the path of a new folder for one piece of work (a compilation), on any machine.
	The full way makes it in TMPDIR, private to its owner. The fallback makes it in imperium/tmp next to the image."
	self canFork ifTrue: [^self temporaryDirectory: aPrefix].
	^(NativeMethodBridge tempDirectory / (aPrefix, '-', self randomHex)) assureExistence pathName! !

!NativeChannel class methodsFor: 'paths'!
removeDirectory: aPath
	"Delete a folder made by workDirectory:, with everything inside. Answer nil, or a text saying what could not be deleted."
	aPath ifNil: [^nil].
	self canFork ifTrue: [^self deleteWithoutFollowingLinks: aPath].
	^[aPath asDirectoryEntry recursiveDelete. nil]
		on: Error
		do: [:e | 'could not delete ', aPath]! !

!NativeChannel class methodsFor: 'paths'!
realpath: aPath
	"Answer the real path (with no link in it), as raw UTF-8 bytes one per character, or nil."
	^[self osProcess accessor realpath: (self rawString: aPath)] on: Error do: [:e | nil]! !

!NativeChannel class methodsFor: 'private'!
rawString: aText
	"Answer the text in UTF-8 with one character per byte: that is what OSProcess hands to the operating system
	(an argument, a path, a variable). A byte String that already is valid UTF-8 (someone encoded it before)
	goes as it is: it is never encoded twice."
	| s b |
	s := aText asString.
	(s class == String and: [(s anySatisfy: [:c | c codePoint > 127]) and: [((NativeResponse stringFromBytes: s asByteArray) at: 2) = 0]])
		ifTrue: [^s].
	b := s asUtf8Bytes.
	^(String new: b size)
		replaceFrom: 1 to: b size with: b startingAt: 1;
		yourself! !

!NativeChannel class methodsFor: 'private'!
stringFromRaw: aString
	"Answer the text of bytes that came from the operating system (a String with one byte per character,
	or a ByteArray), read as UTF-8, tolerantly."
	^(NativeResponse stringFromBytes: aString asByteArray) first! !

!NativeChannel class methodsFor: 'private'!
short: anObject
	"Answer the object printed, cut at 80 characters. For error messages."
	| s |
	s := [anObject printString] on: Error do: [:e | anObject class name].
	^s size > 80 ifTrue: [(s copyFrom: 1 to: 80), '...'] ifFalse: [s]! !

!NativeChannel class methodsFor: 'private'!
readRaw: aPath
	"Answer the bytes of the file, read with the low-level primitive (a file of /proc says its size is 0)."
	| fs buf n s |
	s := WriteStream on: (ByteArray new: 4096).
	fs := aPath asFileEntry readStream.
	[buf := ByteArray new: 65536.
	[(n := fs primRead: fs fileID into: buf startingAt: 1 count: buf size) notNil and: [n > 0]]
		whileTrue: [s nextPutAll: (buf copyFrom: 1 to: n)]]
			ensure: [fs close].
	^s contents! !

!NativeChannel class methodsFor: 'private'!
randomHex
	"Answer 32 random base-16 digits, from /dev/urandom (without it, from the random numbers of the image)."
	| fs buf n h |
	buf := ByteArray new: 16.
	n := 0.
	[fs := '/dev/urandom' asFileEntry readStream.
	[n := fs primRead: fs fileID into: buf startingAt: 1 count: 16] ensure: [fs close]]
		on: Error do: [:e | n := 0].
	n = 16 ifFalse: [1 to: 16 do: [:j | buf at: j put: 256 atRandom - 1]].
	h := '0123456789abcdef'.
	^String streamContents: [:s |
		buf do: [:x | s nextPut: (h at: x // 16 + 1); nextPut: (h at: x \\ 16 + 1)]]! !

!NativeChannel class methodsFor: 'engine'!
isExecutable: aPath
	"Answer whether the path is a file (not a folder) that this process is allowed to run."
	^[aPath asFileEntry exists and: [(self osProcess accessor isExecutable: (self rawString: aPath)) == true]]
		on: Error do: [:e | false]! !

!NativeChannel class methodsFor: 'engine'!
find: aName
	"Answer the absolute path of the program (a file this process may run), looked up in the PATH of the
	process of the virtual machine, or nil. A name with a slash counts as a path (a relative one counts from
	the current folder of the process). An empty or relative piece of the PATH is skipped: the current folder
	is never searched. Without the full way (canFork), the shell of the machine is asked instead."
	| path |
	(aName isString and: [aName notEmpty and: [(aName includes: Character null) not]]) ifFalse: [^nil].
	self canFork ifFalse: [^self findThroughShell: aName asString].
	(aName includes: $/) ifTrue: [| c |
		c := self absolute: aName asString.
		^(self isExecutable: c) ifTrue: [c] ifFalse: [nil]].
	path := self environmentVariable: 'PATH'.
	path ifNil: [^nil].
	(path findTokens: ':') do: [:d |
		(d notEmpty and: [d first = $/]) ifTrue: [| f |
			f := d, '/', aName asString.
			(self isExecutable: f) ifTrue: [^f]]].
	^nil! !

!NativeChannel class methodsFor: 'engine'!
findThroughShell: aName
	"Answer where the shell of the machine finds this program (where on Windows, command -v elsewhere), or nil.
	A name with a slash counts as a path: it is there or it is not. A name with anything but letters, digits,
	dot, dash, underscore and plus is never handed to the shell. Without the FFI package, nil."
	| result found |
	((aName includes: $/) or: [aName includes: $\])
		ifTrue: [^aName asFileEntry exists ifTrue: [aName] ifFalse: [nil]].
	(aName allSatisfy: [:c | c isLetter or: [c isDigit or: ['._-+' includes: c]]]) ifFalse: [^nil].
	NativeMethodBridge canLaunch ifFalse: [^nil].
	result := [self
		runScriptLines: {(NativeMethodBridge isWindows ifTrue: ['where '] ifFalse: ['command -v ']), aName}
		input: #[]] on: Error do: [:e | ^nil].
	result first = 0 ifFalse: [^nil].
	found := (self stringFromRaw: (result at: 2)) lines
		detect: [:each | each withBlanksTrimmed notEmpty]
		ifNone: [^nil].
	^found withBlanksTrimmed! !

!NativeChannel class methodsFor: 'family'!
processesWithMark: aMark
	"Answer the process numbers (except the one of the virtual machine) whose environment has the variable
	IMPERIUM_SEND_ followed by the mark: the engine and everything it started, even an orphaned grandchild
	(only a process that wiped its own environment escapes)."
	| target me found |
	target := 'IMPERIUM_SEND_', aMark, '='.
	me := self osProcess thisOSProcess pid.
	found := OrderedCollection new.
	(['/proc' asDirectoryEntry directoryNames] on: Error do: [:e | #()]) do: [:entry |
		(entry notEmpty and: [entry allSatisfy: [:c | c isDigit]]) ifTrue: [| pid bs |
			pid := entry asNumber.
			pid = me ifFalse: [
				bs := [self readRaw: '/proc/', entry, '/environ'] on: Error do: [:e | #[]].
				(bs asString includesSubString: target) ifTrue: [found add: pid]]]].
	^found! !

!NativeChannel class methodsFor: 'shell fallback'!
quoteForShell: aText
	"Answer the text written so that the shell of this machine takes it as ONE argument, exactly.
	Outside Windows: between single quotes, with each single quote inside written the long way.
	On Windows: between double quotes, with a backslash before each double quote inside and each percent sign doubled."
	| s |
	s := aText asString.
	^NativeMethodBridge isWindows
		ifTrue: ['"', ((s copyReplaceAll: '"' with: '\"') copyReplaceAll: '%' with: '%%'), '"']
		ifFalse: ['''', (s copyReplaceAll: '''' with: '''\'''''), '''']! !

!NativeChannel class methodsFor: 'shell fallback'!
shellCommand: aProgram arguments: aCollection
	"Answer one command line for the shell: the program and each argument, each one quoted, separated by spaces."
	^String streamContents: [:s |
		s nextPutAll: (self quoteForShell: aProgram).
		aCollection do: [:each | s space; nextPutAll: (self quoteForShell: each)]]! !

!NativeChannel class methodsFor: 'shell fallback'!
shellRefusalFor: aCollection
	"Answer nil, or why these words cannot be written in a script for the shell of this machine.
	On Windows a batch file has no way to carry a line break inside an argument."
	NativeMethodBridge isWindows ifFalse: [^nil].
	(aCollection anySatisfy: [:each | each asString anySatisfy: [:c | c = Character lf or: [c = Character cr]]])
		ifTrue: [^'an argument with a line break cannot go through the shell of Windows'].
	^nil! !

!NativeChannel class methodsFor: 'shell fallback'!
scriptTextFor: lines
	"Answer the text of the script file that runs these command lines. On Windows two lines come first:
	one stops cmd from printing each command, the other makes cmd read and write text as UTF-8;
	and the lines end the Windows way."
	| lineEnd |
	lineEnd := NativeMethodBridge isWindows
		ifTrue: [String with: Character cr with: Character lf]
		ifFalse: [String with: Character lf].
	^String streamContents: [:s |
		NativeMethodBridge isWindows ifTrue: [
			s nextPutAll: '@echo off'; nextPutAll: lineEnd.
			s nextPutAll: 'chcp 65001 > NUL < NUL'; nextPutAll: lineEnd].
		lines do: [:each | s nextPutAll: each; nextPutAll: lineEnd]]! !

!NativeChannel class methodsFor: 'shell fallback'!
shellLineFor: scriptPath input: inputPath output: outputPath errors: errorsPath
	"Answer the line that runs the script with its standard input, output and error tied to the three files.
	On Windows the shell (cmd) wants a line with several quoted parts to be inside one more pair of quotes."
	| line |
	line := '"', scriptPath, '" < "', inputPath, '" > "', outputPath, '" 2> "', errorsPath, '"'.
	^NativeMethodBridge isWindows
		ifTrue: ['"', line, '"']
		ifFalse: ['/bin/sh ', line]! !

!NativeChannel class methodsFor: 'shell fallback'!
runScriptLines: lines input: aByteArray
	"Run these command lines through the shell of the machine, with the bytes as their standard input, and wait.
	Answer an Array with three things: the number the shell answered, the bytes written to the output,
	and the bytes written to the error output. Everything passes through temporary files, deleted at the end.
	It is an Error if the image has no FFI package."
	| script input output errors status |
	NativeMethodBridge canLaunch ifFalse: [^self error: NativeMethodBridge missingPackageMessage].
	script := NativeMethodBridge writeBytes: (self scriptTextFor: lines) asUtf8Bytes extension: NativeMethodBridge scriptExtension.
	input := NativeMethodBridge writeBytes: aByteArray extension: 'in'.
	output := (NativeMethodBridge newTempFile: 'out') pathName.
	errors := (NativeMethodBridge newTempFile: 'err') pathName.
	^[status := NativeMethodBridge launch: (self shellLineFor: script input: input output: output errors: errors).
	{status. NativeMethodBridge bytesOfFile: output. NativeMethodBridge bytesOfFile: errors}]
		ensure: [{script. input. output. errors} do: [:each | NativeMethodBridge deleteFile: each]]! !

!NativeChannel methodsFor: 'initialization'!
setEngine: aNameOrPath arguments: aCollection
	"Fill me in. Used only when I am created."
	engine := aNameOrPath.
	arguments := aCollection! !

!NativeChannel methodsFor: 'accessing'!
engine
	"Answer the program I run: a name looked up in the PATH, or a path."
	^engine! !

!NativeChannel methodsFor: 'accessing'!
engines
	"Answer the programs I look for in the PATH, in an Array. For the registry of runners."
	^{engine}! !

!NativeChannel methodsFor: 'accessing'!
arguments
	"Answer the arguments I give to the program (without the helper program text)."
	^arguments! !

!NativeChannel methodsFor: 'accessing'!
timeout
	"Answer how many seconds the program may take. 60 if nobody said."
	^timeout ifNil: [60]! !

!NativeChannel methodsFor: 'accessing'!
timeout: seconds
	"Say how many seconds the program may take. 0 means the time is over at once."
	timeout := seconds! !

!NativeChannel methodsFor: 'accessing'!
inputByFile
	"Answer whether the text goes to the program in a file instead of the standard input."
	^inputByFile == true! !

!NativeChannel methodsFor: 'accessing'!
inputByFile: aBoolean
	"true: the text goes into a file (private, in a folder of this send only, deleted at the end) whose path
	becomes the last argument; the standard input of the program stays empty."
	inputByFile := aBoolean! !

!NativeChannel methodsFor: 'accessing'!
inputExtension
	"Answer the file ending of the input file, used only by the shell fallback. 'txt' if nobody said."
	^inputExtension ifNil: ['txt']! !

!NativeChannel methodsFor: 'accessing'!
inputExtension: aString
	"Say the file ending of the input file for the shell fallback (cmd only runs a file that ends in bat)."
	inputExtension := aString! !

!NativeChannel methodsFor: 'accessing'!
sensitiveInput
	"Answer whether the input is a secret that must never touch the disk."
	^sensitiveInput == true! !

!NativeChannel methodsFor: 'accessing'!
sensitiveInput: aBoolean
	"true: the input (a secret) never touches the disk: only the pipe, up to 65536 bytes; above that, an error."
	sensitiveInput := aBoolean! !

!NativeChannel methodsFor: 'accessing'!
program
	"Answer the helper program text that goes to the engine as its last argument, or nil."
	^program! !

!NativeChannel methodsFor: 'accessing'!
program: aText flag: aFlag
	"Give me a helper program text and the option that makes the engine take a program from its arguments
	(-c for Python, -e for Node and Lua). The full way hands the engine the flag and the text.
	The shell fallback writes the text to a file and hands the engine the path of the file instead."
	program := aText.
	programFlag := aFlag! !

!NativeChannel methodsFor: 'accessing'!
programExtension
	"Answer the file ending of the helper program file, used only by the shell fallback. 'txt' if nobody said."
	^programExtension ifNil: ['txt']! !

!NativeChannel methodsFor: 'accessing'!
programExtension: aString
	"Say the file ending of the helper program file for the shell fallback."
	programExtension := aString! !

!NativeChannel methodsFor: 'accessing'!
fullArguments
	"Answer everything that follows the engine on its command line, the full way:
	my arguments, then the flag and the helper program text when there is one."
	program ifNil: [^arguments asArray].
	^arguments asArray, (programFlag ifNil: [{program}] ifNotNil: [{programFlag. program}])! !

!NativeChannel methodsFor: 'environment'!
environmentAt: aName
	"Answer the value I will give this environment variable for the program, or nil if I do not change it (or remove it)."
	^environment ifNotNil: [environment at: aName asString ifAbsent: [nil]]! !

!NativeChannel methodsFor: 'environment'!
environmentAt: aName put: aValueOrNil
	"Change one environment variable for the program only. nil removes the variable."
	environment ifNil: [environment := Dictionary new].
	environment at: aName asString put: aValueOrNil! !

!NativeChannel methodsFor: 'environment'!
cleanEnvironment
	"Answer whether the program gets a clean environment instead of the one of the image."
	^cleanEnvironment == true! !

!NativeChannel methodsFor: 'environment'!
cleanEnvironment: aBoolean
	"true: the program does not inherit the environment of the virtual machine (a variable of the machine can make
	an interpreter run other code before the text: BASH_ENV, PYTHONPATH, PERL5OPT, LUA_INIT...). It gets only PATH,
	TMPDIR, TZ and the allowed ones (allow:), LANG and LC_ALL set to C.UTF-8, HOME = a throwaway folder of this send
	(deleted at the end), plus what was declared with environmentAt:put:."
	cleanEnvironment := aBoolean! !

!NativeChannel methodsFor: 'environment'!
allowed
	"Answer the names of the variables that pass through a clean environment."
	^allowed ifNil: [#()]! !

!NativeChannel methodsFor: 'environment'!
allow: aCollectionOfNames
	"With a clean environment: these variables of the virtual machine pass to the program as they are
	(for example #('AWS_ACCESS_KEY_ID' 'PGHOST'))."
	allowed := (allowed ifNil: [#()]), (aCollectionOfNames collect: [:n | n asString]) asArray! !

!NativeChannel methodsFor: 'private'!
childEnvironment: aMark home: aDirectoryOrNil
	"Answer the environment of the program: the whole one of the virtual machine, or (clean environment) only PATH,
	TMPDIR, TZ and the allowed ones, with LANG and LC_ALL set to C.UTF-8 and HOME = the throwaway folder of this send;
	then my own changes (environmentAt:put:) and the mark IMPERIUM_SEND_<mark>=1 (it is how a timeout finds
	the whole family of the program)."
	| vm env symbolKeys key |
	vm := self class osProcess thisOSProcess environment.
	symbolKeys := vm isEmpty or: [vm keys anyOne isSymbol].
	key := [:n | symbolKeys ifTrue: [n asSymbol] ifFalse: [n asString]].
	self cleanEnvironment
		ifFalse: [env := vm copy]
		ifTrue: [
			env := Dictionary new.
			(#('PATH' 'TMPDIR' 'TZ'), self allowed asArray) do: [:n |
				(vm at: (key value: n) ifAbsent: [nil]) ifNotNil: [:v | env at: (key value: n) put: v]].
			env at: (key value: 'LANG') put: 'C.UTF-8'.
			env at: (key value: 'LC_ALL') put: 'C.UTF-8'.
			aDirectoryOrNil ifNotNil: [env at: (key value: 'HOME') put: (self class rawString: aDirectoryOrNil)]].
	environment ifNotNil: [
		environment keysAndValuesDo: [:k :v |
			v
				ifNil: [env removeKey: (key value: k) ifAbsent: []]
				ifNotNil: [env at: (key value: k) put: (self class rawString: v)]]].
	env at: (key value: 'IMPERIUM_SEND_', aMark) put: '1'.
	^env! !

!NativeChannel methodsFor: 'private'!
bytesAsString: aByteArray
	"The pipe writes a String; each byte becomes a character of the same value (nothing is re-encoded)."
	^(String new: aByteArray size)
		replaceFrom: 1 to: aByteArray size with: aByteArray startingAt: 1;
		yourself! !

!NativeChannel methodsFor: 'private'!
check
	"Answer nil, or why the program cannot be started (decided before anything is opened)."
	(engine isString and: [engine notEmpty and: [(engine includes: Character null) not]])
		ifFalse: [^'invalid engine: ', (self class short: engine), ' (a text: a name in the PATH or a path)'].
	(arguments notNil and: [arguments isCollection and: [arguments isString not]])
		ifFalse: [^'invalid arguments: ', (self class short: arguments), ' (a collection of texts)'].
	arguments do: [:a |
		(a isString and: [(a includes: Character null) not])
			ifFalse: [^'invalid argument: ', (self class short: a), ' (only text, with no zero character)']].
	(self timeout isNumber and: [self timeout >= 0])
		ifFalse: [^'invalid timeout: ', (self class short: self timeout), ' (seconds, a number >= 0; 0 = over at once)'].
	^nil! !

!NativeChannel methodsFor: 'private'!
responseOutput: outputPair errors: errorsPair code: aCode signal: aSignal executable: aPath timedOut: aBoolean
	"Build the response once the program is over. Each pair is what stringFromBytes: answered: the text and how many
	bytes were replaced. aSignal is the number of the signal that killed the program, or 0.
	text = the output; raw = the error output; the error is nil only when the exit code is 0."
	| message response replaced |
	aBoolean
		ifTrue: [
			response := NativeResponse
				text: outputPair first
				error: 'timed out (', self timeout printString, ' s): ', aPath
				code: nil]
		ifFalse: [
			message := errorsPair first isEmpty
				ifTrue: [aSignal > 0
					ifTrue: ['killed by signal ', aSignal printString]
					ifFalse: ['exit code ', aCode printString]]
				ifFalse: [errorsPair first].
			response := NativeResponse
				text: outputPair first
				error: (aCode = 0 ifTrue: [nil] ifFalse: [message])
				code: aCode].
	response raw: errorsPair first.
	(aBoolean not and: [aCode notNil and: [aCode < 0 and: [errorsPair first notEmpty]]])
		ifTrue: [response warning: 'killed by signal ', aCode negated printString].
	replaced := (outputPair at: 2) + (errorsPair at: 2).
	replaced > 0 ifTrue: [
		response warning: 'the output of the engine was not valid UTF-8: ', replaced printString, ' byte(s) replaced by U+FFFD'].
	^response! !

!NativeChannel methodsFor: 'sending'!
send: aText
	"Run the engine with the whole text in its standard input (as UTF-8) and answer the NativeResponse:
	text = its output, raw = its error output, code = its exit code. Nothing is raised for a program that fails:
	the failure is inside the response.
	The full way (OSProcess, not Windows) is sendThroughFork:. Otherwise the shell fallback (FFI) is
	sendThroughShell:. With neither package the response says which one to load."
	| refusal |
	aText ifNil: [^NativeResponse failure: 'send: nil (nothing to send to the engine)'].
	refusal := self check.
	refusal ifNotNil: [^NativeResponse failure: refusal].
	self class canFork ifTrue: [^self sendThroughFork: aText].
	NativeMethodBridge canLaunch ifTrue: [^self sendThroughShell: aText].
	^NativeResponse failure: NativeMethodBridge missingPackageMessage! !

!NativeChannel methodsFor: 'sending'!
sendThroughFork: aText
	"The full way. Start the engine directly, with the text in its standard input.
	Up to 4096 bytes the input goes through a pipe (it fits whole, the image does not wait); a bigger one goes
	through a file in a folder of this send only (folder 0700, file 0600), deleted right after the engine starts.
	sensitiveInput: never a file (up to 65536 bytes). inputByFile: the text goes in a file whose path is the last
	argument, and the standard input stays empty. Both outputs are read while the engine runs.
	Time over (even when a background grandchild holds the output open): the engine and everything it started
	are killed, code is nil, text and raw = what came out until then.
	A program killed by signal N has code -N."
	| executable bytes args mark directory home file input i o e p out err limit t0 delay done timedOut so se status signal exitCode |
	executable := self class find: engine.
	executable ifNil: [^NativeResponse failure: 'engine not found in PATH: ', engine asString].
	bytes := aText asString asUtf8Bytes.
	(self sensitiveInput and: [bytes size > 65536])
		ifTrue: [^NativeResponse failure: 'sensitive input with ', bytes size printString, ' bytes: above 65536 (the pipe) and it never goes through a file'].
	args := self fullArguments collect: [:a | self class rawString: a].
	mark := self class randomHex.
	done := false.
	timedOut := false.
	^[
		(self inputByFile or: [bytes size > 4096 and: [self sensitiveInput not]])
			ifTrue: [
				directory := self class temporaryDirectory: 'imperium-input'.
				file := directory, '/input'.
				self class write: bytes to: file.
				self inputByFile
					ifTrue: [
						args := args, {self class rawString: file}.
						input := '/dev/null' asFileEntry readStream]
					ifFalse: [input := file asFileEntry readStream]]
			ifFalse: [
				bytes isEmpty
					ifTrue: [input := '/dev/null' asFileEntry readStream]
					ifFalse: [
						i := self class newPipe.
						i setBlocking]].
		(self cleanEnvironment and: [environment isNil or: [(environment includesKey: 'HOME') not]])
			ifTrue: [home := self class temporaryDirectory: 'imperium-home'].
		o := self class newPipe.
		e := self class newPipe.
		p := self class osProcess thisOSProcess
			forkJob: (self class rawString: executable)
			arguments: args
			environment: (self childEnvironment: mark home: home)
			descriptors: {i ifNil: [input] ifNotNil: [i reader]. o writer. e writer}.
		input ifNotNil: [input close. input := nil].
		i ifNotNil: [i reader close].
		o writer close.
		e writer close.
		(directory notNil and: [self inputByFile not]) ifTrue: [
			self class deleteWithoutFollowingLinks: directory.
			directory := nil].
		p
			ifNil: [
				done := true.
				NativeResponse failure: 'the process was not born (OSProcess): ', executable]
			ifNotNil: [
				i ifNotNil: [
					[i writer binary; nextPutAll: (self bytesAsString: bytes); flush] on: Error do: [:x | "the engine left without reading its input"].
					[i writer close] on: Error do: [:x | ]].
				o reader binary.
				e reader binary.
				out := WriteStream on: (ByteArray new: 4096).
				err := WriteStream on: (ByteArray new: 1024).
				limit := (self timeout * 1000) rounded.
				delay := Delay forMilliseconds: 10.
				t0 := Time localMillisecondClock.
				[done or: [timedOut]] whileFalse: [
					out nextPutAll: o reader upToEnd.
					err nextPutAll: e reader upToEnd.
					done := p isComplete and: [o reader atEndOfFile and: [e reader atEndOfFile]].
					done ifFalse: [
						timedOut := Time localMillisecondClock - t0 > limit.
						timedOut ifFalse: [delay wait]]].
				timedOut ifTrue: [
					self killFamily: mark process: p.
					done := true.
					out nextPutAll: o reader upToEnd.
					err nextPutAll: e reader upToEnd].
				so := NativeResponse stringFromBytes: out contents.
				se := NativeResponse stringFromBytes: err contents.
				signal := 0.
				timedOut ifFalse: [
					status := p exitStatus.
					signal := status isInteger ifTrue: [status bitAnd: 16r7F] ifFalse: [0].
					(signal between: 1 and: 16r7E)
						ifTrue: [exitCode := signal negated]
						ifFalse: [
							signal := 0.
							exitCode := p exitCode]].
				self
					responseOutput: so
					errors: se
					code: exitCode
					signal: signal
					executable: executable
					timedOut: timedOut]]
		ensure: [
			(done not and: [p notNil]) ifTrue: [self killFamily: mark process: p].
			input ifNotNil: [[input close] on: Error do: [:x | ]].
			i ifNotNil: [[i reader close] on: Error do: [:x | ]. [i writer close] on: Error do: [:x | ]].
			o ifNotNil: [[o writer close] on: Error do: [:x | ]. [o reader close] on: Error do: [:x | ]].
			e ifNotNil: [[e writer close] on: Error do: [:x | ]. [e reader close] on: Error do: [:x | ]].
			directory ifNotNil: [self class deleteWithoutFollowingLinks: directory].
			home ifNotNil: [self class deleteWithoutFollowingLinks: home]]! !

!NativeChannel methodsFor: 'sending'!
killFamily: aMark process: aProcess
	"Kill (SIGKILL) the engine and every process that carries the mark of this send (grandchildren included,
	even orphaned ones), in up to four rounds."
	1 to: 4 do: [:round | | targets |
		targets := self class processesWithMark: aMark.
		aProcess isComplete ifFalse: [targets addFirst: aProcess pid].
		targets isEmpty ifTrue: [^self].
		targets asSet do: [:pid |
			[self class osProcess thisOSProcess processAccessor primSendSigkillTo: pid] on: Error do: [:x | ]].
		(Delay forMilliseconds: 30 * round) wait]! !

!NativeChannel methodsFor: 'shell fallback'!
shellEnvironmentLines
	"Answer the script lines that set, before the command, the environment variables changed with environmentAt:put:
	(a nil value removes the variable), written the way the shell of this machine wants."
	environment ifNil: [^#()].
	^(environment keys asArray sort: [:a :b | a <= b]) collect: [:name | | v |
		v := environment at: name.
		NativeMethodBridge isWindows
			ifTrue: ['set "', name, '=', (v ifNil: [''] ifNotNil: [v asString copyReplaceAll: '%' with: '%%']), '"']
			ifFalse: [v
				ifNil: ['unset ', name]
				ifNotNil: ['export ', name, '=', (self class quoteForShell: v)]]]! !

!NativeChannel methodsFor: 'shell fallback'!
shellFallbackWarning
	"Answer what every response of the shell fallback must say: which of my promises were not kept."
	^self cleanEnvironment
		ifTrue: ['shell fallback (no OSProcess): no timeout, and the environment was NOT cleaned']
		ifFalse: ['shell fallback (no OSProcess): no timeout']! !

!NativeChannel methodsFor: 'shell fallback'!
sendThroughShell: aText
	"The fallback, for Windows and for an image without OSProcess. The command goes into a script file run by the
	shell of the machine through FFI; the text goes in through a file and both outputs come back through files,
	all in imperium/tmp and all deleted at the end. The helper program text, when there is one, also goes in a file,
	and the engine receives its path instead of the flag and the text.
	When the program fails and the shell cannot find the engine at all, the response says the engine was not found.
	What is NOT kept here: there is no timeout (the image waits as long as the program takes), the environment is
	not cleaned (only the variables set with environmentAt:put: are applied), and a sensitive input is refused,
	because it would touch the disk. The response says so in its warning."
	| paths args refusal bytes result status signal exitCode response |
	self sensitiveInput ifTrue: [
		^NativeResponse failure: 'sensitive input refused: without OSProcess the input would have to touch the disk'].
	paths := OrderedCollection new.
	^[
		args := arguments asArray.
		program ifNotNil: [
			args := args, {paths add: (NativeMethodBridge writeBytes: program asString asUtf8Bytes extension: self programExtension)}].
		bytes := aText asString asUtf8Bytes.
		self inputByFile ifTrue: [
			args := args, {paths add: (NativeMethodBridge writeBytes: bytes extension: self inputExtension)}.
			bytes := #[]].
		refusal := self class shellRefusalFor: {engine}, args.
		refusal
			ifNotNil: [NativeResponse failure: refusal]
			ifNil: [
				result := self class
					runScriptLines: self shellEnvironmentLines, {self class shellCommand: engine arguments: args}
					input: bytes.
				status := result first.
				signal := 0.
				NativeMethodBridge isWindows
					ifTrue: [exitCode := status]
					ifFalse: [
						signal := status bitAnd: 16r7F.
						(signal between: 1 and: 16r7E)
							ifTrue: [exitCode := signal negated]
							ifFalse: [
								signal := 0.
								exitCode := (status bitShift: -8) bitAnd: 16rFF]].
				(exitCode ~= 0 and: [(self class find: engine) isNil])
					ifTrue: [NativeResponse failure: 'engine not found in PATH: ', engine asString]
					ifFalse: [
						response := self
							responseOutput: (NativeResponse stringFromBytes: (result at: 2))
							errors: (NativeResponse stringFromBytes: (result at: 3))
							code: exitCode
							signal: signal
							executable: engine
							timedOut: false.
						response warning: self shellFallbackWarning.
						response]]]
		ensure: [paths do: [:each | NativeMethodBridge deleteFile: each]]! !

!NativeChannel methodsFor: 'printing'!
printOn: aStream
	"Show me in one line, for example: NativeChannel(python3, 60 s)."
	aStream
		nextPutAll: 'NativeChannel(';
		nextPutAll: engine printString;
		nextPutAll: ', ';
		print: self timeout;
		nextPutAll: ' s)'! !

!classDefinition: #NativeCompiledChannel category: #'Legatus'!
Object subclass: #NativeCompiledChannel
	instanceVariableNames: 'compiler arguments compileTimeout runTimeout environment'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Legatus'!
!classDefinition: 'NativeCompiledChannel class' category: #'Legatus'!
NativeCompiledChannel class
	instanceVariableNames: ''!

!NativeCompiledChannel commentStamp: '<historical>' prior: 0!
Compila, depois roda.
compilador (gcc, rustc no PATH) ← programa inteiro por stdin → binário em pasta temporária de um send → roda → pasta some, sempre
Dois NativeChannels por send: compilador, binário
Não compilou → code nil, erro 'did not compile: ...'

De onde — CanalCompilado, família Tubo (TuboC, TuboRust)
Assume — NativeChannel; compilador no PATH
Não provado — rustc (ausente em toda máquina). gcc no Linux: compilou, rodou, acusou um que não compilava
Ver — README § Engines!

!NativeCompiledChannel class methodsFor: 'instance creation'!
compiler: aName arguments: aCollection
	"Create a channel that compiles with this compiler (a name in the PATH) and these arguments, then runs the result."
	^self new setCompiler: aName arguments: aCollection! !

!NativeCompiledChannel methodsFor: 'initialization'!
setCompiler: aName arguments: aCollection
	"Fill me in. Used only when I am created."
	compiler := aName.
	arguments := aCollection! !

!NativeCompiledChannel methodsFor: 'accessing'!
compiler
	"Answer the compiler I use: a name looked up in the PATH."
	^compiler! !

!NativeCompiledChannel methodsFor: 'accessing'!
arguments
	"Answer the arguments I give to the compiler."
	^arguments! !

!NativeCompiledChannel methodsFor: 'accessing'!
engines
	"Answer the programs I look for in the PATH: my compiler. For the registry of runners."
	^{compiler}! !

!NativeCompiledChannel methodsFor: 'accessing'!
compileTimeout
	"Answer how many seconds the compiler may take. 120 if nobody said."
	^compileTimeout ifNil: [120]! !

!NativeCompiledChannel methodsFor: 'accessing'!
compileTimeout: seconds
	"Say how many seconds the compiler may take."
	compileTimeout := seconds! !

!NativeCompiledChannel methodsFor: 'accessing'!
runTimeout
	"Answer how many seconds the compiled program may take. 60 if nobody said."
	^runTimeout ifNil: [60]! !

!NativeCompiledChannel methodsFor: 'accessing'!
runTimeout: seconds
	"Say how many seconds the compiled program may take."
	runTimeout := seconds! !

!NativeCompiledChannel methodsFor: 'accessing'!
timeout
	"Answer how many seconds the compiled program may take. The same as runTimeout, under the name NativeChannel uses."
	^self runTimeout! !

!NativeCompiledChannel methodsFor: 'accessing'!
timeout: seconds
	"Say how many seconds the compiled program may take. The same as runTimeout:."
	self runTimeout: seconds! !

!NativeCompiledChannel methodsFor: 'environment'!
environmentAt: aName
	"Answer the value I will give this environment variable for the compiled program, or nil."
	^environment ifNotNil: [environment at: aName asString ifAbsent: [nil]]! !

!NativeCompiledChannel methodsFor: 'environment'!
environmentAt: aName put: aValueOrNil
	"Change one environment variable for the compiled program only (not for the compiler). nil removes the variable."
	environment ifNil: [environment := Dictionary new].
	environment at: aName asString put: aValueOrNil! !

!NativeCompiledChannel methodsFor: 'private'!
programName
	"Answer the file name of the binary inside the folder of the send: program, with exe at the end on Windows."
	^'program', NativeMethodBridge executableSuffix! !

!NativeCompiledChannel methodsFor: 'sending'!
send: aText
	"Compile the text (it goes to the standard input of the compiler, which is told to write the binary into the
	folder of this send); if it compiled, run the binary with no input.
	Did not compile: code nil, error = 'did not compile: ' and what the compiler said, raw = what the compiler said.
	Compiler missing or out of time: the response of the compiler channel (code nil).
	It ran: the response of the program (code = its exit code).
	The folder is also the TMPDIR of the compiler and of the program, and its path is in the variable NATIVE_DIR.
	It is deleted in every case; if it cannot be deleted, the response stays and gains a warning."
	| directory binary response cleanup runChannel |
	directory := NativeChannel workDirectory: 'imperium-compiled'.
	binary := directory, '/', self programName.
	[
		response := ((NativeChannel engine: compiler arguments: arguments asArray, {'-o'. binary. '-'})
			timeout: self compileTimeout;
			environmentAt: 'TMPDIR' put: directory;
			environmentAt: 'NATIVE_DIR' put: directory;
			yourself) send: aText.
		response code isNil ifFalse: [
			response := response code = 0
				ifTrue: [
					runChannel := (NativeChannel engine: binary arguments: #())
						timeout: self runTimeout;
						environmentAt: 'TMPDIR' put: directory;
						environmentAt: 'NATIVE_DIR' put: directory;
						yourself.
					environment ifNotNil: [
						environment keysAndValuesDo: [:k :v | runChannel environmentAt: k put: v]].
					runChannel send: '']
				ifFalse: [
					(NativeResponse text: nil error: 'did not compile: ', response errorText code: nil)
						raw: response raw;
						yourself]]]
		ensure: [cleanup := NativeChannel removeDirectory: directory].
	cleanup ifNotNil: [response warning: 'cleanup of the folder of the send: ', cleanup].
	^response! !

!classDefinition: #NativeFunction category: #'Legatus'!
Object subclass: #NativeFunction
	instanceVariableNames: 'method symbol returnType argumentTypes libraryPath function allowUntested lastError'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Legatus'!
!classDefinition: 'NativeFunction class' category: #'Legatus'!
NativeFunction class
	instanceVariableNames: ''!

!NativeFunction commentStamp: '<historical>' prior: 0!
C compilado, chamado de dentro da imagem: mesmo processo, sem fork, sem pipe. C que é C, morando como objeto.
method (NativeMethod em C: fonte, testes, status) + symbol (a função) + assinatura em tipos do FFI
compile → biblioteca compartilhada no método (sem sanitizers: a imagem não os carrega) + programa de teste com sanitizers, rodado fora, antes
load → bytes num arquivo de nome único → ExternalLibraryFunction; invokeWithArguments: → callout
Sem testes passando não carrega: C errado dentro do processo derruba a imagem, não o canal. allowUntested: true assume o risco
Tipos — só os do FFI: int32, long, double, char* (string), ponteiro (nome com * no fim), void. Objeto Smalltalk não cruza
Biblioteca nunca descarrega (o FFI do Cuis não tem dlclose): recompilou, arquivo novo; o velho fica até a imagem fechar

De onde — NativeCompiledChannel (peça trocada: executável → biblioteca + callout); NativeMethodBridge systemCall: e CuisGemStoneFFI (o callout)
Assume — FFI (SqueakFFIPrims) para carregar e chamar; Legatus-C (gcc) para compilar e testar
Não provado — Windows (sem gcc nas máquinas); struct por valor; callback
Ver — README § In-process C!

!NativeFunction class methodsFor: 'instance creation'!
named: aSymbol returning: aTypeName arguments: aCollectionOfTypeNames source: aString
	"Create a function: the C text defines a function called aSymbol, that returns aTypeName and takes these
	types. Type names are those of the FFI (#int32, #long, #double, #string, #void), with a * at the end for a pointer (#'double*')."
	^self new setSymbol: aSymbol returning: aTypeName arguments: aCollectionOfTypeNames source: aString! !

!NativeFunction class methodsFor: 'instance creation'!
named: aSymbol returning: aTypeName arguments: aCollectionOfTypeNames source: aString test: aTestString
	"Like the one above, with the tests of the function: assert lines in C. Only a function whose tests passed is loaded."
	^(self named: aSymbol returning: aTypeName arguments: aCollectionOfTypeNames source: aString)
		testCode: aTestString;
		yourself! !

!NativeFunction class methodsFor: 'platform'!
canCall
	"Answer whether the image can load a library and call into it: the FFI package is loaded."
	^Smalltalk includesKey: #ExternalLibraryFunction! !

!NativeFunction class methodsFor: 'platform'!
externalTypeNamed: aTypeName
	"Answer the FFI type for this name: the name of an atomic type of ExternalType (int32, long, double, string, void...),
	with a * at the end for a pointer to it. It is an Error if the FFI package is not loaded or the name is unknown."
	| name pointer types base |
	self canCall ifFalse: [^self error: 'Loading a library needs the FFI package (Feature require: ''FFI'')'].
	types := Smalltalk at: #ExternalType.
	name := aTypeName asString withBlanksTrimmed.
	pointer := name notEmpty and: [name last = $*].
	pointer ifTrue: [name := (name allButLast) withBlanksTrimmed].
	base := (types respondsTo: name asSymbol)
		ifTrue: [types perform: name asSymbol]
		ifFalse: [types atomicTypeNamed: name].
	base ifNil: [^self error: 'Unknown FFI type: ', aTypeName asString].
	^pointer ifTrue: [base asPointerType] ifFalse: [base]! !

!NativeFunction methodsFor: 'initialization'!
setSymbol: aSymbol returning: aTypeName arguments: aCollectionOfTypeNames source: aString
	"Fill me in. Used only when I am created. The C text lives in a NativeMethod without sanitizers:
	the library the image loads must be plain; the test program gets the sanitizers on its own."
	symbol := aSymbol asSymbol.
	returnType := aTypeName.
	argumentTypes := aCollectionOfTypeNames asArray.
	allowUntested := false.
	method := (NativeMethod selector: symbol class: self class language: #c code: aString)
		sanitizers: false;
		yourself! !

!NativeFunction methodsFor: 'accessing'!
method
	"Answer the NativeMethod that holds my C text, my tests and the compiled library."
	^method! !

!NativeFunction methodsFor: 'accessing'!
symbol
	"Answer the name of the C function I call."
	^symbol! !

!NativeFunction methodsFor: 'accessing'!
returnType
	"Answer the FFI type name of what the function answers."
	^returnType! !

!NativeFunction methodsFor: 'accessing'!
argumentTypes
	"Answer the FFI type names of the arguments, in order."
	^argumentTypes! !

!NativeFunction methodsFor: 'accessing'!
sourceCode
	"Answer my C text, exactly as it was written."
	^method sourceCode! !

!NativeFunction methodsFor: 'accessing'!
testCode
	"Answer my tests: assert lines in C, or nil."
	^method testCode! !

!NativeFunction methodsFor: 'accessing'!
testCode: aString
	"Set my tests: assert lines in C, run with the sanitizers before I am loaded."
	method testCode: aString! !

!NativeFunction methodsFor: 'accessing'!
libraryPath
	"Answer the path of the shared library I loaded, or nil if I was not loaded yet. Each load writes a new file."
	^libraryPath! !

!NativeFunction methodsFor: 'accessing'!
function
	"Answer the ExternalLibraryFunction I call through, or nil if I was not loaded yet."
	^function! !

!NativeFunction methodsFor: 'accessing'!
status
	"Answer where I am: #loaded, or the status of my method (#source, #compiled, #tested, #testFailed, #error)."
	^function ifNil: [method status] ifNotNil: [#loaded]! !

!NativeFunction methodsFor: 'accessing'!
lastError
	"Answer why the last compile or load did not work, or nil."
	^lastError ifNil: [method lastError]! !

!NativeFunction methodsFor: 'accessing'!
allowUntested
	"Answer whether I may be loaded without tests that passed. False unless somebody said so."
	^allowUntested! !

!NativeFunction methodsFor: 'accessing'!
allowUntested: aBoolean
	"Say whether I may be loaded without tests. C running inside the process of the image can bring the image down;
	the tests, run with the sanitizers in a process of their own, are what stands between. Say true only knowing that."
	allowUntested := aBoolean! !

!NativeFunction methodsFor: 'testing'!
hasTest
	"Answer whether I carry tests."
	^method hasTest! !

!NativeFunction methodsFor: 'testing'!
isLoaded
	"Answer whether my library is in the process of the image and I can be called."
	^function notNil! !

!NativeFunction methodsFor: 'testing'!
isSafeToLoad
	"Answer whether I may be loaded: compiled, and either my tests passed or somebody allowed me untested.
	A function with tests that failed is never safe."
	method isCompiled ifFalse: [^false].
	self hasTest ifTrue: [^method isTested].
	^allowUntested! !

!NativeFunction methodsFor: 'compiling'!
compile
	"Compile my C text into a shared library (kept as bytes in my method), and when I carry tests, build the test program
	around them, compile it with the sanitizers and run it outside the image. Nothing is loaded here. Answer myself;
	status and lastError say how it went."
	lastError := nil.
	function := nil.
	self hasTest ifTrue: [method compileAndTest] ifFalse: [method compile].
	^self! !

!NativeFunction methodsFor: 'loading'!
load
	"Put my library into the process of the image and get the function ready to call. Compile first if needed.
	I refuse (status #error, lastError says why) when the FFI package is missing, when my tests did not pass,
	or when I have no tests and nobody allowed me untested. Each load writes the library to a new file:
	the FFI of Cuis does not unload libraries, so a file once loaded is never written again. Answer myself."
	(method isCompiled or: [method hasTestFailed]) ifFalse: [self compile].
	method hasTestFailed ifTrue: [^self refuse: 'tests did not pass, not loading: ', (method lastError ifNil: ['']) asString].
	method isCompiled ifFalse: [^self refuse: 'did not compile: ', (method lastError ifNil: ['']) asString].
	self isSafeToLoad ifFalse: [^self refuse: 'no tests: give me tests (assert lines in C) or send allowUntested: true'].
	self class canCall ifFalse: [^self refuse: 'Loading a library needs the FFI package (Feature require: ''FFI'')'].
	^[libraryPath := NativeMethodBridge writeBytes: method compiledBytes extension: NativeMethodBridge libraryExtension.
	function := (Smalltalk at: #ExternalLibraryFunction)
		name: symbol asString
		module: libraryPath
		callType: 0
		returnType: (self class externalTypeNamed: returnType)
		argumentTypes: (argumentTypes collect: [:each | self class externalTypeNamed: each]).
	lastError := nil.
	self]
		on: Error
		do: [:problem | self refuse: problem messageText asString]! !

!NativeFunction methodsFor: 'loading'!
refuse: aString
	"Do not load: remember why, with no function to call. Answer myself."
	function := nil.
	lastError := aString.
	^self! !

!NativeFunction methodsFor: 'loading'!
unload
	"Forget the function. The library stays in the process until the image closes (the FFI of Cuis cannot unload it);
	the file stays where it is. Answer myself."
	function := nil! !

!NativeFunction methodsFor: 'invoking'!
invokeWithArguments: anArray
	"Call the C function with these arguments, in the process of the image, and answer what it answered.
	Loads first if needed; it is an Error when I cannot be loaded. The arguments follow the FFI: numbers for the
	numeric types, a String for string, a ByteArray (or ExternalAddress) for a pointer: the address of its bytes is passed."
	self isLoaded ifFalse: [self load].
	function ifNil: [^self error: 'NativeFunction ', symbol asString, ' cannot be called: ', (lastError ifNil: ['not loaded'])].
	^function invokeWithArguments: anArray! !

!NativeFunction methodsFor: 'invoking'!
value
	"Call the function with no arguments."
	^self invokeWithArguments: #()! !

!NativeFunction methodsFor: 'invoking'!
value: anObject
	"Call the function with one argument."
	^self invokeWithArguments: {anObject}! !

!NativeFunction methodsFor: 'invoking'!
value: anObject value: anotherObject
	"Call the function with two arguments."
	^self invokeWithArguments: {anObject. anotherObject}! !

!NativeFunction methodsFor: 'printing'!
printOn: aStream
	"Show me in one line, for example: NativeFunction(sum_doubles [double(double*, int32), loaded])."
	aStream
		nextPutAll: 'NativeFunction(';
		nextPutAll: symbol asString;
		nextPutAll: ' [';
		nextPutAll: returnType asString;
		nextPut: $(.
	argumentTypes do: [:each | aStream nextPutAll: each asString] separatedBy: [aStream nextPutAll: ', '].
	aStream
		nextPutAll: '), ';
		nextPutAll: self status asString;
		nextPutAll: '])'! !

!classDefinition: #NativeRunner category: #'Legatus'!
Object subclass: #NativeRunner
	instanceVariableNames: 'language channel'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Legatus'!
!classDefinition: 'NativeRunner class' category: #'Legatus'!
NativeRunner class
	instanceVariableNames: ''!

!NativeRunner commentStamp: '<historical>' prior: 0!
Uma linguagem de fora. Abstrata: uma subclasse por linguagem.
Subclasse diz — language; channelNew; prepare: (texto antes de ir); processResponse: (resposta ao voltar)
run: texto → engine → NativeResponse, sempre; problema dentro da resposta, nada levantado. run:then: em segundo plano
execute:input: → texto de um NativeMethod num canal novo; input → JSON em NATIVE_INPUT
compile: → biblioteca compartilhada guardada no método (canCompile). test: → programa de teste do método (canTest)
engines / enginesInPath — programas que procuro e onde estão
Class-side protocol lists installed runners and resolves a language to its runner.

De onde — fusão de Tubo (canal, pronunciar:, ouvir:, registro por reflexão — família Tubo) com o primeiro NativeRunner desta sessão (compile, execute, test, available); português traduzido
Assume — NativeChannel
Não provado — psql contra um servidor de verdade; lua 5.2+. No fork (OSProcess): Lua, Nix, SQL, Rust, Node
Ver — README § Packages, § Engines!

!NativeRunner class methodsFor: 'registry'!
isConcrete
	"Answer whether this class really builds a channel: channelNew is written below NativeRunner
	and is not just a note saying that a subclass must write it."
	| m |
	m := self lookupSelector: #channelNew.
	^m notNil and: [m methodClass ~~ NativeRunner and: [(m hasLiteral: #subclassResponsibility) not]]! !

!NativeRunner class methodsFor: 'registry'!
concreteRunnerClasses
	"Answer the runner classes of the image that really build a channel, found by looking at the image now,
	in alphabetical order."
	^((self allSubclasses select: [:each | each isConcrete])
		asSortedCollection: [:a :b | a name <= b name]) asArray! !

!NativeRunner class methodsFor: 'registry'!
forLanguage: aLanguageSymbol
	"Answer the runner of this language, or nil if no loaded runner handles it.
	The class hierarchy is the registry: every concrete subclass is asked."
	self concreteRunnerClasses do: [:each | | r |
		r := [each new] on: Error do: [:e | nil].
		(r notNil and: [r language = aLanguageSymbol]) ifTrue: [^r]].
	^nil! !

!NativeRunner class methodsFor: 'registry'!
installedRunners
	"Answer one Array for each concrete runner class of the image, in alphabetical order, with three things:
	the name of the class, the short name of the runner, and each of its engines paired with the path where it was
	found on this machine (or nil). A runner that cannot build its channel shows the engines it manages to name."
	^self concreteRunnerClasses collect: [:each | | r |
		r := [each new] on: Error do: [:e | nil].
		{each name asString.
		r ifNil: [each name asString] ifNotNil: [[r name] on: Error do: [:e | each name asString]].
		r ifNil: [#()] ifNotNil: [r enginesInPath]}]! !

!NativeRunner class methodsFor: 'registry'!
languages
	"Answer the languages that have a concrete runner in the image, in alphabetical order."
	| langs |
	langs := OrderedCollection new.
	self concreteRunnerClasses do: [:each | | r |
		r := [each new] on: Error do: [:e | nil].
		(r notNil and: [r language notNil]) ifTrue: [langs add: r language]].
	^langs asArray sort! !

!NativeRunner class methodsFor: 'registry'!
availableLanguages
	"Answer the languages whose program is installed on this machine, in alphabetical order."
	| langs |
	langs := OrderedCollection new.
	self concreteRunnerClasses do: [:each | | r |
		r := [each new] on: Error do: [:e | nil].
		(r notNil and: [r language notNil and: [r isAvailable]]) ifTrue: [langs add: r language]].
	^langs asArray sort! !

!NativeRunner class methodsFor: 'registry'!
summary
	"Answer installedRunners as text, one line per runner: its name, its class, and each engine with the path found
	on this machine or the word ABSENT."
	^String streamContents: [:s |
		self installedRunners do: [:entry |
			s nextPutAll: (entry at: 2) asString; nextPutAll: ' ('; nextPutAll: (entry at: 1); nextPutAll: '):'.
			(entry at: 3) isEmpty ifTrue: [s nextPutAll: ' no engine in PATH'].
			(entry at: 3) do: [:a |
				s space; nextPutAll: a key; nextPutAll: ' -> '; nextPutAll: (a value ifNil: ['ABSENT'])].
			s nextPut: Character lf]]! !

!NativeRunner class methodsFor: 'running'!
compile: aNativeMethod
	"Compile the method with the runner of its language. Answer the method."
	| runner |
	runner := self forLanguage: aNativeMethod language.
	runner ifNil: [^aNativeMethod failWith: 'No runner for language ', aNativeMethod language printString].
	^runner compile: aNativeMethod! !

!NativeRunner class methodsFor: 'running'!
execute: aNativeMethod input: anObject
	"Run the method with the runner of its language and answer the NativeResponse."
	| runner |
	runner := self forLanguage: aNativeMethod language.
	runner ifNil: [^(NativeResponse failure: 'No runner for language ', aNativeMethod language printString)].
	^runner execute: aNativeMethod input: anObject! !

!NativeRunner methodsFor: 'accessing'!
language
	"Answer the language I handle, as a Symbol: #c, #python... Each subclass answers its own."
	^language! !

!NativeRunner methodsFor: 'accessing'!
language: aSymbol
	"Say which language I handle. Only useful for a runner whose class does not fix the language."
	language := aSymbol! !

!NativeRunner methodsFor: 'accessing'!
name
	"Answer my short name, made from the name of my class: NativePythonRunner answers Python."
	| short |
	short := ((self class name asString copyReplaceAll: 'Native' with: '') copyReplaceAll: 'Runner' with: '').
	^short isEmpty ifTrue: [self class name asString] ifFalse: [short]! !

!NativeRunner methodsFor: 'testing'!
canCompile
	"Answer whether I turn text into a binary kept in the method. Compilers answer true."
	^false! !

!NativeRunner methodsFor: 'testing'!
canExecute
	"Answer whether I can run text now and bring back what it said. True when my class builds a channel."
	^self class isConcrete! !

!NativeRunner methodsFor: 'testing'!
canTest
	"Answer whether I know how to build and run the test program of a method."
	^false! !

!NativeRunner methodsFor: 'testing'!
isAvailable
	"Answer whether at least one of my outside programs is installed on this machine."
	^self enginesInPath anySatisfy: [:each | each value notNil]! !

!NativeRunner methodsFor: 'channel'!
channel
	"Answer my channel. It is built the first time it is asked for and kept."
	^channel ifNil: [channel := self channelNew]! !

!NativeRunner methodsFor: 'channel'!
channel: aChannel
	"Use this channel instead of the one I would build."
	channel := aChannel! !

!NativeRunner methodsFor: 'channel'!
channelNew
	"Answer a new channel, set up for my engine. Each subclass writes this."
	^self subclassResponsibility! !

!NativeRunner methodsFor: 'channel'!
channelFor: anObject
	"Answer a fresh channel for one execution. anObject, when not nil, is written as JSON
	in the environment variable NATIVE_INPUT of the program."
	| fresh |
	fresh := self channelNew.
	anObject ifNotNil: [fresh environmentAt: 'NATIVE_INPUT' put: (NativeMethodBridge serialize: anObject)].
	^fresh! !

!NativeRunner methodsFor: 'engines'!
engineCandidates
	"Answer the names of the outside programs that can do my work, the preferred one first."
	^#()! !

!NativeRunner methodsFor: 'engines'!
engine
	"Answer the first of my candidates that is installed on this machine. If none is, answer the first one:
	running it will say that it is missing."
	^self engineCandidates
		detect: [:each | ([NativeChannel find: each] on: Error do: [:e | nil]) notNil]
		ifNone: [self engineCandidates first]! !

!NativeRunner methodsFor: 'engines'!
engines
	"Answer the names of the programs I look for in the PATH: my candidates and the ones of my channel,
	each name once, in alphabetical order."
	| c all |
	all := OrderedCollection new.
	[all addAll: self engineCandidates] on: Error do: [:e | ].
	c := [self channel] on: Error do: [:e | nil].
	c ifNotNil: [[all addAll: c engines] on: Error do: [:e | ]].
	^((all select: [:m | m isString and: [m notEmpty]]) collect: [:m | m asString]) asSet asSortedCollection asArray! !

!NativeRunner methodsFor: 'engines'!
enginesInPath
	"Answer each of my engines paired with the path where it was found on this machine, or with nil (missing)."
	^self engines collect: [:m |
		m -> ([NativeChannel find: m] on: Error do: [:e | nil])]! !

!NativeRunner methodsFor: 'running'!
prepare: aText
	"Answer what really goes to the engine. Here it is the text itself; a subclass may add something around it."
	^aText asString! !

!NativeRunner methodsFor: 'running'!
processResponse: aNativeResponse
	"The channel answered. Answer the response; a subclass may refine it (separate the value from the printed output)."
	^aNativeResponse! !

!NativeRunner methodsFor: 'running'!
run: aText
	"Send the text to my engine and wait. Always answer a NativeResponse, with any problem inside it:
	a nil text, an error or a warning raised on the way, and a channel that answers something else all become an error response."
	^self run: aText through: nil! !

!NativeRunner methodsFor: 'running'!
run: aText through: aChannelOrNil
	"Like run:, through the given channel. nil means my own channel."
	| response |
	aText ifNil: [^(NativeResponse failure: 'nothing to run: the text is nil') runner: self name; yourself].
	response := [self processResponse: ((aChannelOrNil ifNil: [self channel]) send: (self prepare: aText))]
		on: Error, Warning
		do: [:e | e return: (NativeResponse failure: e class name, ': ', e messageText asString)].
	(response isKindOf: NativeResponse) ifFalse: [
		response := NativeResponse failure: 'the channel answered ', ([response printString] on: Error do: [:e | response class name]), ' (a NativeResponse was expected)'].
	^response runner: self name; yourself! !

!NativeRunner methodsFor: 'running'!
run: aText then: aBlock
	"Do not freeze the screen: run in a background process and give the NativeResponse to the block, in that same
	process. Answer the process. A nil block is an Error here, before anything runs. An error inside the block
	brings nothing down: it is written to the Transcript."
	| p |
	aBlock ifNil: [^self error: 'run:then: needs a block with one argument (it was nil)'].
	p := [| response |
		response := self run: aText.
		[aBlock value: response]
			on: Error, Warning
			do: [:e |
				[Transcript newLine; show: 'NativeRunner ', self name, ' run:then: the block failed: ', e class name, ': ', e messageText asString]
					on: Error do: [:x | ].
				e return: nil]] newProcess.
	p priority: Processor userBackgroundPriority.
	p name: 'NativeRunner ', self name, ' run:then:'.
	p resume.
	^p! !

!NativeRunner methodsFor: 'running'!
execute: aNativeMethod input: anObject
	"Run the text of the method now, on a fresh channel, and answer the NativeResponse.
	The text goes to the standard input of my engine. anObject, when not nil, reaches the program as JSON
	in the environment variable NATIVE_INPUT. Nothing is raised: any problem is inside the response."
	| fresh |
	self canExecute ifFalse: [
		^(NativeResponse failure: self name, ' cannot execute text') runner: self name; yourself].
	fresh := [self channelFor: anObject]
		on: Error
		do: [:e | ^(NativeResponse failure: e class name, ': ', e messageText asString) runner: self name; yourself].
	^self run: aNativeMethod sourceCode through: fresh! !

!NativeRunner methodsFor: 'compiling'!
compile: aNativeMethod
	"Compile the text of the method to a binary and keep it in the method. Answer the method.
	Here, for a language that is not compiled, the method is marked with the reason. Compiling subclasses write their own."
	^aNativeMethod failWith: 'Compiler not configured for ', aNativeMethod language asString! !

!NativeRunner methodsFor: 'compiling'!
compile: aNativeMethod engine: aCompilerName arguments: aCollection named: aFileName
	"Compile the text of the method with this compiler and these arguments into a file with this name, inside a
	folder used only for this compilation. The text goes to the standard input of the compiler.
	If the file appeared, its bytes are kept in the method (#compiled); otherwise the method is marked with what
	the compiler said (#error). The folder is deleted at the end. Answer the method. Nothing is raised."
	| directory output response |
	^[directory := NativeChannel workDirectory: 'imperium-build'.
	output := directory, '/', aFileName.
	[response := ((NativeChannel engine: aCompilerName arguments: aCollection asArray, {'-o'. output. '-'})
		timeout: self compileTimeout;
		environmentAt: 'TMPDIR' put: directory;
		yourself) send: aNativeMethod sourceCode.
	(response ok and: [output asFileEntry exists])
		ifTrue: [aNativeMethod storeCompiled: output asFileEntry binaryContents]
		ifFalse: [aNativeMethod failWith: (response errorText ifNil: ['The compiler produced no file']) asString]]
		ensure: [NativeChannel removeDirectory: directory]]
		on: Error
		do: [:problem | aNativeMethod failWith: problem messageText asString]! !

!NativeRunner methodsFor: 'compiling'!
compileTimeout
	"Answer how many seconds a compilation may take."
	^120! !

!NativeRunner methodsFor: 'compiling'!
test: aNativeMethod
	"Build the test program of the method, run it, and mark the method #tested or #testFailed. Answer the method.
	Here, for a language with no test harness, the method is marked with the reason. Testing subclasses write their own."
	^aNativeMethod failTestWith: 'Test harness not configured for ', aNativeMethod language asString! !

!NativeRunner methodsFor: 'printing'!
printOn: aStream
	"Show me in one line, for example: NativePythonRunner(python). Nothing outside the image is asked."
	aStream
		nextPutAll: self class name;
		nextPut: $(;
		nextPutAll: self language asString;
		nextPut: $)! !

!classDefinition: #NativeMethodRegistry category: #'Legatus'!
Object subclass: #NativeMethodRegistry
	instanceVariableNames: 'methods'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Legatus'!
!classDefinition: 'NativeMethodRegistry class' category: #'Legatus'!
NativeMethodRegistry class
	instanceVariableNames: 'default'!

!NativeMethodRegistry commentStamp: '<historical>' prior: 0!
Lista de todos os NativeMethods da imagem. default — a lista compartilhada.
Responde — métodos por classe; por linguagem; um por nome e classe; summary, uma linha por método

De onde — esta sessão, com o primeiro NativeMethod; sem ancestral Tubo
Assume — nada
Não provado — só métodos de teste; centenas, não
Ver — README § Usage!

!NativeMethodRegistry class methodsFor: 'accessing'!
default
	"Answer the one shared list of the image. It is created the first time it is asked for."
	^default ifNil: [default := self new]! !

!NativeMethodRegistry class methodsFor: 'accessing'!
reset
	"Throw the shared list away. The next #default starts an empty one."
	default := nil! !

!NativeMethodRegistry methodsFor: 'initialization'!
initialize
	"Start with an empty list."
	super initialize.
	methods := OrderedCollection new! !

!NativeMethodRegistry methodsFor: 'accessing'!
methods
	"Answer all my methods, in the order they were registered."
	^methods! !

!NativeMethodRegistry methodsFor: 'accessing'!
register: aNativeMethod
	"Add a method to the list. Answer the method."
	^methods add: aNativeMethod! !

!NativeMethodRegistry methodsFor: 'accessing'!
methodsForClass: aClass
	"Answer the methods that belong to this class."
	^methods select: [:each | each ownerClass == aClass]! !

!NativeMethodRegistry methodsFor: 'accessing'!
methodsForLanguage: aSymbol
	"Answer the methods written in this language (#c, #rust...)."
	^methods select: [:each | each language = aSymbol]! !

!NativeMethodRegistry methodsFor: 'accessing'!
at: aSelector forClass: aClass
	"Answer the method with this name in this class, or nil if there is none."
	^methods
		detect: [:each | each selector = aSelector and: [each ownerClass == aClass]]
		ifNone: [nil]! !

!NativeMethodRegistry methodsFor: 'compiling'!
compileAll
	"Compile every method that is not compiled yet. Each one records its own success or error."
	methods do: [:each | each isCompiled ifFalse: [each compile]]! !

!NativeMethodRegistry methodsFor: 'printing'!
summary
	"Answer a text with one line per method, for example: MyClass>>doSomething [c, compiled]."
	^String streamContents: [:stream |
		methods
			do: [:each | stream nextPutAll: each descriptionLine]
			separatedBy: [stream newLine]]! !

!NativeMethodRegistry methodsFor: 'printing'!
printOn: aStream
	"Show me in one line, for example: NativeMethodRegistry (5 methods)."
	aStream
		nextPutAll: 'NativeMethodRegistry (';
		print: methods size;
		nextPutAll: ' methods)'! !

!classDefinition: #NativeMethodBridge category: #'Legatus'!
Object subclass: #NativeMethodBridge
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Legatus'!
!classDefinition: 'NativeMethodBridge class' category: #'Legatus'!
NativeMethodBridge class
	instanceVariableNames: ''!

!NativeMethodBridge commentStamp: '<historical>' prior: 0!
Serviços pequenos entre a imagem e o lado de fora. Sem estado; tudo no lado de classe.
serialize: objeto → JSON. Leitura → NativeResponse readJson:
Arquivos temporários → pasta ao lado da imagem
Máquina — Windows ou não; extensões de arquivo
launch: linha → shell da máquina, via FFI (fallback do NativeChannel)

De onde — esta sessão; leitor JSON próprio saiu na fusão
Assume — FFI para launch:; JSON para ler
Não provado — serialize: escapa não-ASCII e ordena chaves; nenhum programa reclamou
Ver — README § Prerequisites!

!NativeMethodBridge class methodsFor: 'json writing'!
serialize: anObject
	"Answer anObject written as JSON text. I understand text, numbers, true, false, nil, lists and dictionaries.
	The text I answer has only plain ASCII characters, so no program misreads it."
	^String streamContents: [:stream | self write: anObject on: stream]! !

!NativeMethodBridge class methodsFor: 'json writing'!
write: anObject on: aStream
	"Write anObject as JSON, choosing the form by what it is. It is an Error if I do not know the kind."
	anObject isNil ifTrue: [^aStream nextPutAll: 'null'].
	anObject == true ifTrue: [^aStream nextPutAll: 'true'].
	anObject == false ifTrue: [^aStream nextPutAll: 'false'].
	anObject isString ifTrue: [^self writeString: anObject on: aStream].
	anObject isNumber ifTrue: [^self writeNumber: anObject on: aStream].
	(anObject isKindOf: Dictionary) ifTrue: [^self writeDictionary: anObject on: aStream].
	anObject isCollection ifTrue: [^self writeList: anObject on: aStream].
	^self error: 'Cannot write as JSON: ', anObject printString! !

!NativeMethodBridge class methodsFor: 'json writing'!
writeNumber: aNumber on: aStream
	"Write a number. Whole numbers go as they are; the others go as decimals.
	JSON has no way to say infinity or not-a-number, so those go as null."
	| float |
	aNumber isInteger ifTrue: [^aStream print: aNumber].
	float := aNumber asFloat.
	(float isNaN or: [float isInfinite]) ifTrue: [^aStream nextPutAll: 'null'].
	aStream print: float! !

!NativeMethodBridge class methodsFor: 'json writing'!
writeString: aString on: aStream
	"Write a text between double quotes, character by character."
	aStream nextPut: $".
	aString do: [:each | self writeCharacter: each on: aStream].
	aStream nextPut: $"! !

!NativeMethodBridge class methodsFor: 'json writing'!
writeCharacter: aCharacter on: aStream
	"Write one character of a text. The quote and the backslash get a backslash before them,
	line ends and tabs get their short names, and everything outside plain ASCII is written as a code."
	| charCode |
	charCode := aCharacter codePoint.
	charCode = 34 ifTrue: [^aStream nextPutAll: '\"'].
	charCode = 92 ifTrue: [^aStream nextPutAll: '\\'].
	charCode = 10 ifTrue: [^aStream nextPutAll: '\n'].
	charCode = 13 ifTrue: [^aStream nextPutAll: '\r'].
	charCode = 9 ifTrue: [^aStream nextPutAll: '\t'].
	(charCode between: 32 and: 126) ifTrue: [^aStream nextPut: aCharacter].
	self writeCode: charCode on: aStream! !

!NativeMethodBridge class methodsFor: 'json writing'!
writeCode: anInteger on: aStream
	"Write a character by its number, in the \uXXXX form. JSON only has four digits, so a number
	above 65535 is written as the pair of codes (surrogates) that JSON uses for it."
	| rest |
	anInteger <= 16rFFFF ifTrue: [^self writeFourDigitCode: anInteger on: aStream].
	rest := anInteger - 16r10000.
	self writeFourDigitCode: 16rD800 + (rest // 1024) on: aStream.
	self writeFourDigitCode: 16rDC00 + (rest \\ 1024) on: aStream! !

!NativeMethodBridge class methodsFor: 'json writing'!
writeFourDigitCode: anInteger on: aStream
	"Write \u followed by the number in base 16, with zeros on the left up to four digits."
	| digits |
	digits := anInteger printStringBase: 16.
	aStream nextPutAll: '\u'.
	4 - digits size timesRepeat: [aStream nextPut: $0].
	aStream nextPutAll: digits! !

!NativeMethodBridge class methodsFor: 'json writing'!
writeList: aCollection on: aStream
	"Write a collection as a JSON list: its items between square brackets, separated by commas."
	aStream nextPut: $[.
	aCollection
		do: [:each | self write: each on: aStream]
		separatedBy: [aStream nextPut: $,].
	aStream nextPut: $]! !

!NativeMethodBridge class methodsFor: 'json writing'!
writeDictionary: aDictionary on: aStream
	"Write a Dictionary as a JSON object: key and value pairs between curly brackets.
	The keys are written in alphabetical order, so the same Dictionary always gives the same text."
	aStream nextPut: ${.
	(self sortedKeysOf: aDictionary)
		do: [:each | self writeKey: each of: aDictionary on: aStream]
		separatedBy: [aStream nextPut: $,].
	aStream nextPut: $}! !

!NativeMethodBridge class methodsFor: 'json writing'!
writeKey: aKey of: aDictionary on: aStream
	"Write one pair of a Dictionary: the key as text, a colon, the value."
	self writeString: aKey asString on: aStream.
	aStream nextPut: $:.
	self write: (aDictionary at: aKey) on: aStream! !

!NativeMethodBridge class methodsFor: 'json writing'!
sortedKeysOf: aDictionary
	"Answer the keys of the Dictionary ordered by their text."
	^aDictionary keys asArray sort: [:a :b | a asString <= b asString]! !

!NativeMethodBridge class methodsFor: 'json reading'!
deserialize: aJsonString
	"Answer the Smalltalk objects that the JSON text describes. The reading is done by NativeResponse readJson:
	(the JSON package of the image, after the text was fixed by normalizedJson:). It is an Error if that package is not loaded."
	^NativeResponse readJson: aJsonString! !

!NativeMethodBridge class methodsFor: 'temporary files'!
tempDirectory
	"Answer the folder for temporary files: imperium/tmp next to the image. Create it if missing."
	^(DirectoryEntry smalltalkImageDirectory / 'imperium' / 'tmp') assureExistence! !

!NativeMethodBridge class methodsFor: 'temporary files'!
newTempFile: anExtension
	"Answer a file in the temporary folder, with this ending and a name nobody is using. The file is not created.
	The name has only letters, digits and underscores, because some compilers take the name of the file as the name of the program."
	| file |
	[file := self tempDirectory // ('nm_', Time millisecondClockValue printString, '_',
		1000000 atRandom printString, '.', anExtension).
	file exists] whileTrue.
	^file! !

!NativeMethodBridge class methodsFor: 'temporary files'!
writeToTempFile: aString extension: anExtension
	"Write the text, as UTF-8, to a new temporary file with this ending. Answer the full path of the file, as a String."
	^self writeBytes: aString asUtf8Bytes extension: anExtension! !

!NativeMethodBridge class methodsFor: 'temporary files'!
writeBytes: aByteArray extension: anExtension
	"Write the bytes, exactly as they are, to a new temporary file with this ending. Answer the full path of the file, as a String."
	| file |
	file := self newTempFile: anExtension.
	file forceWriteStreamDo: [:stream | stream binary. stream nextPutAll: aByteArray].
	^file pathName! !

!NativeMethodBridge class methodsFor: 'temporary files'!
readTempFile: aPath
	"Answer the text of the file at this path (read as UTF-8, tolerantly), and delete the file."
	| text |
	text := (NativeResponse stringFromBytes: (self bytesOfFile: aPath)) first.
	self deleteFile: aPath.
	^text! !

!NativeMethodBridge class methodsFor: 'temporary files'!
bytesOfFile: aPath
	"Answer the bytes of the file at this path. If the file is not there, answer no bytes."
	| file |
	file := aPath asFileEntry.
	file exists ifFalse: [^#[]].
	^file binaryContents! !

!NativeMethodBridge class methodsFor: 'temporary files'!
deleteFile: aPath
	"Delete the file at this path, if it is there. A file that refuses to go is left alone."
	| file |
	file := aPath asFileEntry.
	[file exists ifTrue: [file delete]] on: Error do: [:e | ]! !

!NativeMethodBridge class methodsFor: 'platform'!
isWindows
	"Answer whether the image is running on Windows."
	^Smalltalk platformName = 'Win32'! !

!NativeMethodBridge class methodsFor: 'platform'!
scriptExtension
	"Answer the file ending of a shell script on this machine: 'bat' on Windows, 'sh' elsewhere."
	^self isWindows ifTrue: ['bat'] ifFalse: ['sh']! !

!NativeMethodBridge class methodsFor: 'platform'!
libraryExtension
	"Answer the file ending of a shared library on this machine: 'dll' on Windows, 'so' elsewhere."
	^self isWindows ifTrue: ['dll'] ifFalse: ['so']! !

!NativeMethodBridge class methodsFor: 'platform'!
executableSuffix
	"Answer what the name of a program file ends with on this machine: '.exe' on Windows, nothing elsewhere."
	^self isWindows ifTrue: ['.exe'] ifFalse: ['']! !

!NativeMethodBridge class methodsFor: 'platform'!
cLibraryName
	"Answer the file name of the C library of this machine, where the function named system lives."
	self isWindows ifTrue: [^'msvcrt.dll'].
	^Smalltalk platformName = 'Mac OS'
		ifTrue: ['libc.dylib']
		ifFalse: ['libc.so.6']! !

!NativeMethodBridge class methodsFor: 'running commands'!
canLaunch
	"Answer whether the image can hand a line to the shell of the machine: the FFI package is loaded."
	^Smalltalk includesKey: #ExternalLibraryFunction! !

!NativeMethodBridge class methodsFor: 'running commands'!
missingPackageMessage
	"Answer the text of the error for an image that has no way to run outside programs."
	^self isWindows
		ifTrue: ['Running outside programs needs the FFI package (Feature require: ''FFI'')']
		ifFalse: ['Running outside programs needs the OSProcess package (Feature require: ''OSProcess'') or, as a fallback, the FFI package (Feature require: ''FFI'')']! !

!NativeMethodBridge class methodsFor: 'running commands'!
launch: aShellLine
	"Hand the line to the shell of the machine and wait for it to end. Answer the number the shell answered.
	This is the fallback of NativeChannel; it needs the FFI package. Without it, it is an Error."
	self canLaunch ifFalse: [^self error: self missingPackageMessage].
	^self systemCall: aShellLine! !

!NativeMethodBridge class methodsFor: 'running commands'!
systemCall: aShellLine
	"Run the line with the function named system of the C library, called through FFI. That function hands the line
	to the shell (cmd /c on Windows, sh -c elsewhere) and only comes back when it ended; the whole image waits meanwhile.
	The FFI classes are looked up by name, so this package loads in an image without FFI. Answer the number system answered."
	| types function |
	types := Smalltalk at: #ExternalType.
	function := (Smalltalk at: #ExternalLibraryFunction)
		name: 'system'
		module: self cLibraryName
		callType: 0
		returnType: types long
		argumentTypes: {types string}.
	^function invokeWithArguments: {aShellLine}! !

