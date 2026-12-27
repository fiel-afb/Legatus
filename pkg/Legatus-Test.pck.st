'From Legatus'!
'Description Testes do núcleo do Legatus: NativeMethod, NativeResponse, NativeChannel, NativeFunction, runner abstrato e bridge. Nenhum motor é iniciado, exceto pelos testes de NativeFunction quando acham gcc e FFI (sem eles passam sem fazer nada). Cada pacote de runner traz os próprios testes.'!
!provides: 'Legatus-Test' 1 0!
!requires: 'Legatus' 1 1 nil!
SystemOrganization addCategory: #'Legatus-Test'!


!classDefinition: #NativeMethodTest category: #'Legatus-Test'!
TestCase subclass: #NativeMethodTest
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Legatus-Test'!
!classDefinition: 'NativeMethodTest class' category: #'Legatus-Test'!
NativeMethodTest class
	instanceVariableNames: ''!

!NativeMethodTest commentStamp: '' prior: 0!
Testes de NativeSource, NativeMethod e NativeMethodRegistry. Nenhum compilador real: a máquina pode não ter.!

!NativeMethodTest methodsFor: 'fixtures'!
threeLineC
	"Answer a small C function written on three lines."
	^'int one(void) {
	return 1;
}'! !

!NativeMethodTest methodsFor: 'tests'!
testCreateSource
	"A new source remembers its language and its text."
	| src |
	src := NativeSource language: #sql source: 'select 1'.
	self assert: src language equals: #sql.
	self assert: src sourceCode equals: 'select 1'.
	self assert: src browseSource equals: 'select 1'.
	self assert: (NativeSource c: 'int x;') isC.
	self assert: (NativeSource rust: 'fn f() {}') isRust.
	self deny: src isAsm! !

!NativeMethodTest methodsFor: 'tests'!
testCreateMethod
	"A new method remembers its name, its class and its source."
	| src method |
	src := NativeSource c: self threeLineC.
	method := NativeMethod selector: #one class: Object source: src.
	self assert: method selector equals: #one.
	self assert: method ownerClass == Object.
	self assert: method source == src.
	self assert: method language equals: #c.
	self assert: method sourceCode equals: self threeLineC! !

!NativeMethodTest methodsFor: 'tests'!
testRegistration
	"Registered methods can be found by class, by language, and by name and class."
	| registry inC inRust |
	registry := NativeMethodRegistry new.
	inC := registry register: (NativeMethod selector: #one class: Object language: #c code: 'int x;').
	inRust := registry register: (NativeMethod selector: #two class: String language: #rust code: 'fn f() {}').
	self assert: registry methods size equals: 2.
	self assert: (registry methodsForClass: Object) asArray equals: {inC}.
	self assert: (registry methodsForLanguage: #rust) asArray equals: {inRust}.
	self assert: (registry at: #two forClass: String) == inRust.
	self assert: (registry at: #two forClass: Object) isNil! !

!NativeMethodTest methodsFor: 'tests'!
testLineCount
	"A text written on three lines counts three lines; no text counts zero."
	self assert: (NativeSource c: self threeLineC) lineCount equals: 3.
	self assert: (NativeSource c: 'int x;') lineCount equals: 1.
	self assert: (NativeSource language: #c source: nil) lineCount equals: 0! !

!NativeMethodTest methodsFor: 'tests'!
testStatusBeforeCompile
	"Before compiling, a method is only text: no binary and no error."
	| method |
	method := NativeMethod selector: #one class: Object language: #c code: 'int x;'.
	self assert: method status equals: #source.
	self deny: method isCompiled.
	self deny: method hasError.
	self assert: method compiledBytes isNil.
	self assert: method lastError isNil! !

!NativeMethodTest methodsFor: 'tests'!
testPrintOn
	"Sources, methods and the registry show themselves in the agreed one-line format."
	| method registry |
	method := NativeMethod selector: #one class: Object language: #c code: self threeLineC.
	registry := NativeMethodRegistry new.
	registry register: method.
	self assert: method source printString equals: 'NativeSource(c, 3 lines)'.
	self assert: method printString equals: 'NativeMethod(Object>>one [c, source])'.
	self assert: registry printString equals: 'NativeMethodRegistry (1 methods)'.
	self assert: registry summary equals: 'Object>>one [c, source]'! !

!NativeMethodTest methodsFor: 'tests'!
testCompileNotConfigured
	"Compiling a language with no compiler set up (GLSL) ends in an error that says so."
	| method |
	method := NativeMethod selector: #shade class: Object language: #glsl code: 'void main() {}'.
	self assert: method compile == method.
	self assert: method hasError.
	self assert: method status equals: #error.
	self assert: method lastError equals: 'Compiler not configured for glsl'.
	self assert: method compiledBytes isNil! !

!NativeMethodTest methodsFor: 'tests'!
testCompileInterpretedLanguage
	"A language that has a runner but is not compiled (Python) also ends in an error that says so, and nothing is run."
	| method |
	method := NativeMethod selector: #hello class: Object language: #python code: 'print(1)'.
	self assert: method compile == method.
	self assert: method hasError.
	self assert: method lastError equals: 'Compiler not configured for python'! !

!NativeMethodTest methodsFor: 'tests'!
testStoreCompiled
	"When a runner hands over a binary, the method keeps it and becomes #compiled; a failure afterwards wipes it."
	| method |
	method := NativeMethod selector: #one class: Object language: #c code: self threeLineC.
	self assert: (method storeCompiled: #[1 2 3]) == method.
	self assert: method isCompiled.
	self assert: method compiledBytes equals: #[1 2 3].
	self assert: method lastError isNil.
	method failWith: 'broken'.
	self assert: method hasError.
	self assert: method compiledBytes isNil.
	self assert: method lastError equals: 'broken'! !

!NativeMethodTest methodsFor: 'tests'!
testTestCodeAccessor
	"Tests can be set and read back, alone or at creation. A method made the old way has none."
	| method |
	method := NativeMethod selector: #one class: Object language: #c code: self threeLineC.
	self assert: method testCode isNil.
	method testCode: 'assert(one() == 1);'.
	self assert: method testCode equals: 'assert(one() == 1);'.
	method := NativeMethod
		selector: #one
		class: Object
		language: #c
		code: self threeLineC
		test: 'assert(one() > 0);'.
	self assert: method testCode equals: 'assert(one() > 0);'.
	self assert: method sourceCode equals: self threeLineC.
	self assert: method status equals: #source! !

!NativeMethodTest methodsFor: 'tests'!
testSanitizersDefault
	"The memory checkers start on for C and Rust, off for the others, and can be changed."
	| method |
	self assert: (NativeMethod selector: #one class: Object language: #c code: 'int x;') sanitizers.
	self assert: (NativeMethod selector: #two class: Object language: #rust code: 'fn f() {}') sanitizers.
	self deny: (NativeMethod selector: #three class: Object language: #python code: 'pass') sanitizers.
	method := NativeMethod selector: #one class: Object language: #c code: 'int x;'.
	method sanitizers: false.
	self deny: method sanitizers.
	method := NativeMethod
		selector: #one
		class: Object
		language: #c
		code: 'int x;'
		test: nil
		sanitizers: false.
	self deny: method sanitizers! !

!NativeMethodTest methodsFor: 'tests'!
testSanitizerFlags
	"Each language answers its own options for the memory checkers; languages without them answer nothing.
	The options reach the compiler only when sanitizers is true."
	| inC inRust inPython |
	inC := NativeMethod selector: #one class: Object language: #c code: 'int x;'.
	inRust := NativeMethod selector: #two class: Object language: #rust code: 'fn f() {}'.
	inPython := NativeMethod selector: #three class: Object language: #python code: 'pass'.
	self assert: inC sanitizerFlags equals: '-fsanitize=address,undefined -g -O0'.
	self assert: inRust sanitizerFlags equals: '-C sanitizer=address'.
	self assert: inPython sanitizerFlags equals: ''.
	self assert: inC sanitizerSuffix equals: ' -fsanitize=address,undefined -g -O0'.
	self assert: inPython sanitizerSuffix equals: ''.
	self assert: inC sanitizerArguments equals: #('-fsanitize=address,undefined' '-g' '-O0').
	self assert: inRust sanitizerArguments equals: #('-C' 'sanitizer=address').
	self assert: inPython sanitizerArguments equals: #().
	inC sanitizers: false.
	self assert: inC sanitizerSuffix equals: ''.
	self assert: inC sanitizerArguments equals: #()! !

!NativeMethodTest methodsFor: 'tests'!
testHasTest
	"A method has tests only when its test text is there and not empty."
	| method |
	method := NativeMethod selector: #one class: Object language: #c code: self threeLineC.
	self deny: method hasTest.
	method testCode: ''.
	self deny: method hasTest.
	method testCode: 'assert(one() == 1);'.
	self assert: method hasTest.
	method testCode: nil.
	self deny: method hasTest! !

!NativeMethodTest methodsFor: 'tests'!
testCompileAndTestNotConfigured
	"With no compiler set up for the language (GLSL), compileAndTest stops at the compilation:
	the error says so and the tests never run."
	| method |
	method := NativeMethod
		selector: #shade
		class: Object
		language: #glsl
		code: 'void main() {}'
		test: 'assert(1);'.
	self assert: method compileAndTest == method.
	self assert: method hasError.
	self assert: method status equals: #error.
	self assert: method lastError equals: 'Compiler not configured for glsl'.
	self deny: method isTested.
	self deny: method hasTestFailed.
	self assert: method compiledBytes isNil! !

!NativeMethodTest methodsFor: 'tests'!
testHarnessSource
	"The C test program holds the two includes, my source, my tests inside main, and the final message."
	| method harness |
	method := NativeMethod
		selector: #one
		class: Object
		language: #c
		code: self threeLineC
		test: 'assert(one() == 1);'.
	harness := method testHarnessSource.
	self assert: (harness findString: '#include <assert.h>' startingAt: 1) = 1.
	self assert: (harness findString: self threeLineC startingAt: 1) > 0.
	self assert: (harness findString: 'int main() {' startingAt: 1) > (harness findString: self threeLineC startingAt: 1).
	self assert: (harness findString: 'assert(one() == 1);' startingAt: 1) > (harness findString: 'int main() {' startingAt: 1).
	self assert: (harness findString: 'ALL TESTS PASSED' startingAt: 1) > 0! !

!NativeMethodTest methodsFor: 'tests'!
testRecordTestResponse
	"The answer of the test program decides: the final message means #tested; anything else means #testFailed
	with what the program said; silence gets a fixed sentence."
	| method |
	method := NativeMethod selector: #one class: Object language: #c code: self threeLineC.
	method storeCompiled: #[1].
	method recordTestResponse: (NativeResponse text: 'ALL TESTS PASSED' error: nil code: 0).
	self assert: method isTested.
	self assert: method isCompiled.
	self assert: method lastError isNil.
	method recordTestResponse: (NativeResponse text: '' error: 'Assertion failed' code: 134).
	self assert: method hasTestFailed.
	self assert: method lastError equals: 'Assertion failed'.
	self assert: method compiledBytes equals: #[1].
	method recordTestResponse: (NativeResponse text: '' error: nil code: 0).
	self assert: method hasTestFailed.
	self assert: method lastError equals: 'The test program said nothing and did not finish'! !

!NativeMethodTest methodsFor: 'tests'!
testExecuteUnknownLanguage
	"Executing a method whose language has no runner answers an error response; nothing is raised."
	| response |
	response := (NativeMethod selector: #shade class: Object language: #glsl code: 'void main() {}') execute.
	self deny: response ok.
	self assert: response errorText equals: 'No runner for language #glsl'! !

!classDefinition: #NativeResponseTest category: #'Legatus-Test'!
TestCase subclass: #NativeResponseTest
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Legatus-Test'!
!classDefinition: 'NativeResponseTest class' category: #'Legatus-Test'!
NativeResponseTest class
	instanceVariableNames: ''!

!NativeResponseTest commentStamp: '' prior: 0!
Testes de NativeResponse: bytes → UTF-8 sem perda silenciosa, JSON corrigido, impresso separado do valor, protocolo da resposta. Nenhum programa de fora.!

!NativeResponseTest methodsFor: 'fixtures'!
marker
	"Answer the UTF-8 bytes of the mark that separates the printed output from the value."
	^NativeResponse valueMarker asUtf8Bytes! !

!NativeResponseTest methodsFor: 'fixtures'!
codePointsOf: aString
	"Answer the numbers of the characters of the text, in an Array."
	^(1 to: aString size) collect: [:index | (aString at: index) codePoint]! !

!NativeResponseTest methodsFor: 'tests'!
testFailure
	"An error response is not ok and has no code; a nil error is still an error."
	| response |
	response := NativeResponse failure: 'broken'.
	self deny: response ok.
	self assert: response errorText equals: 'broken'.
	self assert: response text isNil.
	self assert: response code isNil.
	response := NativeResponse failure: nil.
	self deny: response ok.
	self assert: response errorText notNil! !

!NativeResponseTest methodsFor: 'tests'!
testValueStripsLineEnds
	"value is the text without the line ends at its end; the text itself stays whole; nil stays nil."
	| lf cr response |
	lf := String with: Character lf.
	cr := String with: Character cr.
	response := NativeResponse text: 'a', lf, 'b', cr, lf, lf error: nil code: 0.
	self assert: response ok.
	self assert: response value equals: 'a', lf, 'b'.
	self assert: response text size equals: 6.
	self assert: (NativeResponse text: 'plain' error: nil code: 0) value equals: 'plain'.
	self assert: (NativeResponse text: nil error: nil code: 0) value isNil.
	self assert: (NativeResponse text: 42 error: nil code: 0) value equals: '42'! !

!NativeResponseTest methodsFor: 'tests'!
testWarningsAccumulate
	"Several warnings stay together, separated by a semicolon; a nil warning adds nothing."
	| response |
	response := NativeResponse text: 'x' error: nil code: 0.
	self assert: response warning isNil.
	response warning: nil.
	self assert: response warning isNil.
	response warning: 'first'.
	response warning: 'second'.
	self assert: response warning equals: 'first; second'! !

!NativeResponseTest methodsFor: 'tests'!
testPrintOn
	"A response shows its runner, an arrow, and the value or the error; the warning comes at the end."
	| response |
	response := NativeResponse text: 'hello', (String with: Character lf) error: nil code: 0.
	self assert: response printString equals: 'Native -> hello'.
	response runner: 'Python'; warning: 'careful'.
	self assert: response printString equals: 'Python -> hello [warning: careful]'.
	self assert: (NativeResponse failure: 'broken') printString equals: 'Native ERROR -> broken'.
	self assert: (NativeResponse text: nil error: nil code: 0) printString equals: 'Native -> (no text)'! !

!NativeResponseTest methodsFor: 'tests'!
testStringFromBytesValid
	"Valid UTF-8 comes back as the same characters, with nothing replaced: plain letters, an accented letter
	(2 bytes), the euro sign (3 bytes), an emoji (4 bytes), and the zero byte."
	| pair |
	pair := NativeResponse stringFromBytes: #[97 195 169 226 130 172 240 159 152 128 0 98].
	self assert: (pair at: 2) equals: 0.
	self assert: pair first size equals: 6.
	self assert: (self codePointsOf: pair first) equals: #(97 233 8364 128512 0 98).
	pair := NativeResponse stringFromBytes: #[].
	self assert: pair first isEmpty.
	self assert: (pair at: 2) equals: 0! !

!NativeResponseTest methodsFor: 'tests'!
testStringFromBytesInvalid
	"Every byte that is not valid UTF-8 becomes U+FFFD and is counted; the valid bytes around it survive."
	| pair |
	pair := NativeResponse stringFromBytes: #[97 255 98].
	self assert: (pair at: 2) equals: 1.
	self assert: (self codePointsOf: pair first) equals: #(97 65533 98).
	"a Latin-1 accented letter alone is not UTF-8"
	pair := NativeResponse stringFromBytes: #[99 233].
	self assert: (pair at: 2) equals: 1.
	self assert: (self codePointsOf: pair first) equals: #(99 65533).
	"a sequence cut short at the end: each of its bytes is replaced"
	pair := NativeResponse stringFromBytes: #[97 226 130].
	self assert: (pair at: 2) equals: 2.
	self assert: (self codePointsOf: pair first) equals: #(97 65533 65533).
	"a loose continuation byte"
	pair := NativeResponse stringFromBytes: #[128 97].
	self assert: (pair at: 2) equals: 1.
	self assert: (self codePointsOf: pair first) equals: #(65533 97)! !

!NativeResponseTest methodsFor: 'tests'!
testUtf8Length
	"The length of a sequence is 2, 3 or 4 when it is valid, and 0 for every forbidden form."
	self assert: (NativeResponse utf8Length: #[195 169] at: 1) equals: 2.
	self assert: (NativeResponse utf8Length: #[226 130 172] at: 1) equals: 3.
	self assert: (NativeResponse utf8Length: #[240 159 152 128] at: 1) equals: 4.
	self assert: (NativeResponse utf8Length: #[97 195 169] at: 2) equals: 2.
	"overlong forms: a slash written with 2 bytes, and with 3 bytes"
	self assert: (NativeResponse utf8Length: #[192 175] at: 1) equals: 0.
	self assert: (NativeResponse utf8Length: #[224 128 175] at: 1) equals: 0.
	"a surrogate (U+D800) written directly"
	self assert: (NativeResponse utf8Length: #[237 160 128] at: 1) equals: 0.
	"above U+10FFFF"
	self assert: (NativeResponse utf8Length: #[244 144 128 128] at: 1) equals: 0.
	self assert: (NativeResponse utf8Length: #[245 128 128 128] at: 1) equals: 0.
	"cut short, and a bad continuation byte"
	self assert: (NativeResponse utf8Length: #[226 130] at: 1) equals: 0.
	self assert: (NativeResponse utf8Length: #[226 40 172] at: 1) equals: 0.
	self assert: (NativeResponse utf8Length: #[240 159 152 40] at: 1) equals: 0! !

!NativeResponseTest methodsFor: 'tests'!
testNormalizedJsonExponent
	"Outside a quoted text the capital E of an exponent becomes small; inside a quoted text nothing changes."
	self assert: (NativeResponse normalizedJson: '[1E+17, 2.5E-3]') equals: '[1e+17, 2.5e-3]'.
	self assert: (NativeResponse normalizedJson: '{"E": "1E5"}') equals: '{"E": "1E5"}'.
	self assert: (NativeResponse normalizedJson: '["a\"E", 1E2]') equals: '["a\"E", 1e2]'! !

!NativeResponseTest methodsFor: 'tests'!
testNormalizedJsonSurrogatePair
	"An escaped pair of half-characters inside a quoted text becomes the one character it stands for.
	A lone half, an escaped backslash before a u, and the same letters outside a quoted text are left alone."
	| fixed |
	fixed := NativeResponse normalizedJson: '"\uD83D\uDE00"'.
	self assert: fixed size equals: 3.
	self assert: (fixed at: 2) codePoint equals: 128512.
	fixed := NativeResponse normalizedJson: '"\ud83d\ude00x"'.
	self assert: (fixed at: 2) codePoint equals: 128512.
	self assert: fixed size equals: 4.
	self assert: (NativeResponse normalizedJson: '"\uD83D"') equals: '"\uD83D"'.
	self assert: (NativeResponse normalizedJson: '"\u00e9"') equals: '"\u00e9"'.
	self assert: (NativeResponse normalizedJson: '"\\uD83D\\uDE00"') equals: '"\\uD83D\\uDE00"'! !

!NativeResponseTest methodsFor: 'tests'!
testSurrogatePairAndHex
	"The helpers of normalizedJson: read 4 base-16 digits, and recognize a pair only when both halves are in range."
	self assert: (NativeResponse hex4: '00e9' asUtf8Bytes at: 1) equals: 233.
	self assert: (NativeResponse hex4: 'D83D' asUtf8Bytes at: 1) equals: 16rD83D.
	self assert: (NativeResponse hex4: '12g4' asUtf8Bytes at: 1) isNil.
	self assert: (NativeResponse hex4: '123' asUtf8Bytes at: 1) isNil.
	self assert: (NativeResponse surrogatePair: '\uD83D\uDE00' asUtf8Bytes at: 1) equals: 128512.
	self assert: (NativeResponse surrogatePair: '\uD83D\u0041' asUtf8Bytes at: 1) isNil.
	self assert: (NativeResponse surrogatePair: '\u0041\uDE00' asUtf8Bytes at: 1) isNil.
	self assert: (NativeResponse surrogatePair: '\uD83D' asUtf8Bytes at: 1) isNil! !

!NativeResponseTest methodsFor: 'tests'!
testReadJson
	"With the JSON package in the image, a JSON text becomes Smalltalk objects, with the two fixes applied.
	Without the package, reading is an Error that names it."
	| result |
	(Smalltalk includesKey: #Json) ifFalse: [
		^self should: [NativeResponse readJson: '[1]'] raise: Error].
	result := NativeResponse readJson: '{"name": "Ana", "big": 1E+3, "list": [1, true, null]}'.
	self assert: (result at: 'name') equals: 'Ana'.
	self assert: (result at: 'big') equals: 1000.
	self assert: (result at: 'list') asArray equals: {1. true. nil}.
	result := NativeResponse readJson: '"\uD83D\uDE00"'.
	self assert: result size equals: 1.
	self assert: result first codePoint equals: 128512! !

!NativeResponseTest methodsFor: 'tests'!
testValueMarker
	"The mark is the record separator character, the words native:value, and the record separator character."
	| marker |
	marker := NativeResponse valueMarker.
	self assert: marker size equals: 14.
	self assert: marker first codePoint equals: 30.
	self assert: marker last codePoint equals: 30.
	self assert: (marker copyFrom: 2 to: 13) equals: 'native:value'! !

!NativeResponseTest methodsFor: 'tests'!
testSeparateValue
	"What comes before the mark is the printed output; what comes after is the value."
	| response |
	response := NativeResponse
		text: (UnicodeString fromUtf8Bytes: 'hello ' asUtf8Bytes, self marker, '42' asUtf8Bytes)
		error: nil
		code: 0.
	self assert: response printed isNil.
	self assert: response separateValue == response.
	self assert: response printed equals: 'hello '.
	self assert: response text equals: '42'.
	self assert: response value equals: '42'! !

!NativeResponseTest methodsFor: 'tests'!
testSeparateValueLastMarker
	"When the program itself printed the mark, the cut is made at the LAST one. Accented text survives on both sides."
	| response |
	response := NativeResponse
		text: (UnicodeString fromUtf8Bytes: #[195 169], self marker, 'x' asUtf8Bytes, self marker, #[226 130 172])
		error: nil
		code: 0.
	response separateValue.
	self assert: response text size equals: 1.
	self assert: response text first codePoint equals: 8364.
	self assert: response printed first codePoint equals: 233.
	self assert: response printed size equals: 16! !

!NativeResponseTest methodsFor: 'tests'!
testSeparateValueWithoutMarker
	"Without the mark (the program failed before the value) the whole text counts as printed and the text stays.
	An empty value and a text that is not a String are handled too."
	| response |
	response := NativeResponse text: 'only printed' error: 'failed' code: 1.
	response separateValue.
	self assert: response printed equals: 'only printed'.
	self assert: response text equals: 'only printed'.
	response := NativeResponse text: (UnicodeString fromUtf8Bytes: 'out' asUtf8Bytes, self marker) error: nil code: 0.
	response separateValue.
	self assert: response printed equals: 'out'.
	self assert: response text isEmpty.
	response := NativeResponse text: nil error: 'failed' code: nil.
	response separateValue.
	self assert: response printed isNil.
	self assert: response text isNil! !

!classDefinition: #NativeChannelTest category: #'Legatus-Test'!
TestCase subclass: #NativeChannelTest
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Legatus-Test'!
!classDefinition: 'NativeChannelTest class' category: #'Legatus-Test'!
NativeChannelTest class
	instanceVariableNames: ''!

!NativeChannelTest commentStamp: '' prior: 0!
Testes do que NativeChannel decide antes de iniciar um programa: defaults, o que recusa, argumentos, linha de shell. Nenhum programa de fora.!

!NativeChannelTest methodsFor: 'tests'!
testDefaults
	"A new channel has 60 seconds, the environment of the image, and no special handling of its input."
	| channel |
	channel := NativeChannel engine: 'python3' arguments: #('-I').
	self assert: channel engine equals: 'python3'.
	self assert: channel engines equals: #('python3').
	self assert: channel arguments equals: #('-I').
	self assert: channel timeout equals: 60.
	self deny: channel cleanEnvironment.
	self deny: channel inputByFile.
	self deny: channel sensitiveInput.
	self assert: channel allowed isEmpty.
	self assert: channel program isNil.
	self assert: channel printString equals: 'NativeChannel(''python3'', 60 s)'! !

!NativeChannelTest methodsFor: 'tests'!
testSettings
	"Every setting can be changed and read back; allow: adds names; a variable can be set and then removed."
	| channel |
	channel := NativeChannel engine: 'psql' arguments: #().
	channel
		timeout: 5;
		cleanEnvironment: true;
		inputByFile: true;
		sensitiveInput: true;
		allow: #('PGHOST');
		allow: #(#PGUSER).
	self assert: channel timeout equals: 5.
	self assert: channel cleanEnvironment.
	self assert: channel inputByFile.
	self assert: channel sensitiveInput.
	self assert: channel allowed equals: #('PGHOST' 'PGUSER').
	self assert: (channel environmentAt: 'NO_COLOR') isNil.
	channel environmentAt: 'NO_COLOR' put: '1'.
	self assert: (channel environmentAt: 'NO_COLOR') equals: '1'.
	channel environmentAt: #NO_COLOR put: nil.
	self assert: (channel environmentAt: 'NO_COLOR') isNil! !

!NativeChannelTest methodsFor: 'tests'!
testFullArguments
	"The helper program text follows the arguments, after its flag; without a helper only the arguments go."
	| channel |
	channel := NativeChannel engine: 'python3' arguments: #('-I').
	self assert: channel fullArguments equals: #('-I').
	channel program: 'print(1)' flag: '-c'.
	self assert: channel fullArguments equals: #('-I' '-c' 'print(1)').
	channel program: 'print(2)' flag: nil.
	self assert: channel fullArguments equals: #('-I' 'print(2)')! !

!NativeChannelTest methodsFor: 'tests'!
testSendNil
	"Sending nil answers an error response; no program is started."
	| response |
	response := (NativeChannel engine: 'python3' arguments: #()) send: nil.
	self deny: response ok.
	self assert: response errorText equals: 'send: nil (nothing to send to the engine)'! !

!NativeChannelTest methodsFor: 'tests'!
testRefusals
	"A channel that is badly set up answers an error response that says what is wrong, before starting anything."
	| response |
	response := (NativeChannel engine: nil arguments: #()) send: 'x'.
	self deny: response ok.
	self assert: (response errorText beginsWith: 'invalid engine').
	response := (NativeChannel engine: '' arguments: #()) send: 'x'.
	self assert: (response errorText beginsWith: 'invalid engine').
	response := (NativeChannel engine: 'python3' arguments: nil) send: 'x'.
	self assert: (response errorText beginsWith: 'invalid arguments').
	response := (NativeChannel engine: 'python3' arguments: '-I') send: 'x'.
	self assert: (response errorText beginsWith: 'invalid arguments').
	response := (NativeChannel engine: 'python3' arguments: #('-I' 3)) send: 'x'.
	self assert: (response errorText beginsWith: 'invalid argument:').
	response := ((NativeChannel engine: 'python3' arguments: #()) timeout: -1; yourself) send: 'x'.
	self assert: (response errorText beginsWith: 'invalid timeout').
	response := ((NativeChannel engine: 'python3' arguments: #()) timeout: 'soon'; yourself) send: 'x'.
	self assert: (response errorText beginsWith: 'invalid timeout')! !

!NativeChannelTest methodsFor: 'tests'!
testFindRejectsBadNames
	"Looking up something that cannot be the name of a program answers nil without asking the machine."
	self assert: (NativeChannel find: nil) isNil.
	self assert: (NativeChannel find: '') isNil.
	self assert: (NativeChannel find: 42) isNil.
	self assert: (NativeChannel find: (String with: $a with: Character null)) isNil! !

!NativeChannelTest methodsFor: 'tests'!
testRawString
	"Text handed to the operating system is UTF-8 with one character per byte; plain text is unchanged;
	and the way back gives the original text."
	| accented raw |
	accented := UnicodeString fromUtf8Bytes: #[99 195 169].
	raw := NativeChannel rawString: accented.
	self assert: raw class equals: String.
	self assert: raw size equals: 3.
	self assert: ((1 to: raw size) collect: [:index | (raw at: index) codePoint]) equals: #(99 195 169).
	self assert: (NativeChannel rawString: 'plain') equals: 'plain'.
	self assert: (NativeChannel stringFromRaw: raw) equals: accented! !

!NativeChannelTest methodsFor: 'tests'!
testRandomHex
	"The random mark has 32 base-16 digits, and two of them are never the same."
	| first second |
	first := NativeChannel randomHex.
	second := NativeChannel randomHex.
	self assert: first size equals: 32.
	self assert: (first allSatisfy: [:each | '0123456789abcdef' includes: each]).
	self deny: first = second! !

!NativeChannelTest methodsFor: 'tests'!
testShort
	"A long printed object is cut at 80 characters for error messages."
	self assert: (NativeChannel short: 42) equals: '42'.
	self assert: (NativeChannel short: (String new: 200 withAll: $a)) size equals: 83! !

!NativeChannelTest methodsFor: 'tests'!
testShellCommand
	"For the shell fallback the program and each argument are quoted so that the shell takes each one whole."
	| line |
	line := NativeChannel shellCommand: 'node' arguments: #('a b' '').
	NativeMethodBridge isWindows
		ifTrue: [
			self assert: line equals: '"node" "a b" ""'.
			self assert: (NativeChannel quoteForShell: '50%') equals: '"50%%"'.
			self assert: (NativeChannel quoteForShell: 'say "hi"') equals: '"say \"hi\""']
		ifFalse: [
			self assert: line equals: '''node'' ''a b'' '''''.
			self assert: (NativeChannel quoteForShell: 'it''s') equals: '''it''\''''s''']! !

!NativeChannelTest methodsFor: 'tests'!
testResponseAssembly
	"Once a program is over the channel builds the response the same way on every machine: exit code 0 is ok;
	another code is an error with what the program complained about, or with the code when it said nothing;
	a signal is a negative code; time over has no code; replaced bytes become a warning."
	| channel response |
	channel := NativeChannel engine: 'x' arguments: #().
	response := channel responseOutput: {'out'. 0} errors: {''. 0} code: 0 signal: 0 executable: '/bin/x' timedOut: false.
	self assert: response ok.
	self assert: response text equals: 'out'.
	self assert: response code equals: 0.
	self assert: response raw equals: ''.
	self assert: response warning isNil.
	response := channel responseOutput: {'out'. 0} errors: {'bad thing'. 0} code: 2 signal: 0 executable: '/bin/x' timedOut: false.
	self deny: response ok.
	self assert: response errorText equals: 'bad thing'.
	self assert: response raw equals: 'bad thing'.
	self assert: response code equals: 2.
	response := channel responseOutput: {''. 0} errors: {''. 0} code: 3 signal: 0 executable: '/bin/x' timedOut: false.
	self assert: response errorText equals: 'exit code 3'.
	response := channel responseOutput: {''. 0} errors: {''. 0} code: -9 signal: 9 executable: '/bin/x' timedOut: false.
	self assert: response errorText equals: 'killed by signal 9'.
	self assert: response code equals: -9.
	response := channel responseOutput: {''. 0} errors: {'core'. 0} code: -11 signal: 11 executable: '/bin/x' timedOut: false.
	self assert: response errorText equals: 'core'.
	self assert: response warning equals: 'killed by signal 11'.
	response := channel responseOutput: {'partial'. 1} errors: {''. 2} code: nil signal: 0 executable: '/bin/x' timedOut: true.
	self assert: response errorText equals: 'timed out (60 s): /bin/x'.
	self assert: response code isNil.
	self assert: response text equals: 'partial'.
	self assert: response warning equals: 'the output of the engine was not valid UTF-8: 3 byte(s) replaced by U+FFFD'! !

!NativeChannelTest methodsFor: 'tests'!
testCompiledChannelDefaults
	"A compiling channel has 120 seconds to compile and 60 to run, and names its compiler as its engine."
	| channel |
	channel := NativeCompiledChannel compiler: 'gcc' arguments: #('-x' 'c').
	self assert: channel compiler equals: 'gcc'.
	self assert: channel arguments equals: #('-x' 'c').
	self assert: channel engines equals: #('gcc').
	self assert: channel compileTimeout equals: 120.
	self assert: channel runTimeout equals: 60.
	channel timeout: 5.
	self assert: channel runTimeout equals: 5.
	channel environmentAt: 'NATIVE_INPUT' put: '1'.
	self assert: (channel environmentAt: 'NATIVE_INPUT') equals: '1'! !

!classDefinition: #NativeRunnerTestChannel category: #'Legatus-Test'!
Object subclass: #NativeRunnerTestChannel
	instanceVariableNames: 'received'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Legatus-Test'!
!classDefinition: 'NativeRunnerTestChannel class' category: #'Legatus-Test'!
NativeRunnerTestChannel class
	instanceVariableNames: ''!

!NativeRunnerTestChannel commentStamp: '' prior: 0!
Canal de mentira para os testes. Não inicia programa: guarda o texto recebido e responde uma resposta fixa no formato de célula (algo impresso, a marca do valor, o valor 7).!

!NativeRunnerTestChannel methodsFor: 'accessing'!
received
	"Answer the last text I was sent."
	^received! !

!NativeRunnerTestChannel methodsFor: 'accessing'!
engines
	"I look for no program."
	^#()! !

!NativeRunnerTestChannel methodsFor: 'sending'!
send: aText
	"Remember the text and answer a fixed good response: something printed, the value mark, the value 7."
	received := aText.
	^NativeResponse
		text: (UnicodeString fromUtf8Bytes: 'printed ' asUtf8Bytes, NativeResponse valueMarker asUtf8Bytes, '7' asUtf8Bytes)
		error: nil
		code: 0! !

!classDefinition: #NativeRunnerTest category: #'Legatus-Test'!
TestCase subclass: #NativeRunnerTest
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Legatus-Test'!
!classDefinition: 'NativeRunnerTest class' category: #'Legatus-Test'!
NativeRunnerTest class
	instanceVariableNames: ''!

!NativeRunnerTest commentStamp: '' prior: 0!
Testes do runner abstrato e da bridge, sem runner concreto. Cada pacote de runner traz os testes do seu.!

!NativeRunnerTest methodsFor: 'fixtures'!
abstractRunner
	"Answer an abstract runner given a language, so that the registry and run: can be exercised without an engine."
	^NativeRunner new language: #test; yourself! !

!NativeRunnerTest methodsFor: 'tests'!
testRegistryDefaults
	"NativeRunner class finds, by looking at the image, one runner for each concrete runner class that is loaded."
	| languages |
	languages := NativeRunner languages.
	self assert: languages size equals: NativeRunner concreteRunnerClasses size.
	self assert: languages equals: languages copy sort.
	languages do: [:lang |
		self assert: (NativeRunner forLanguage: lang) language equals: lang]! !

!NativeRunnerTest methodsFor: 'tests'!
testUnknownLanguage
	"Asking for a language nobody handles answers nil."
	self assert: (NativeRunner forLanguage: #fortran) isNil! !

!NativeRunnerTest methodsFor: 'tests'!
testIsConcrete
	"The abstract runner builds no channel and is never listed; every class NativeRunner lists really builds one."
	| classes |
	self deny: NativeRunner isConcrete.
	classes := NativeRunner concreteRunnerClasses.
	self deny: (classes includes: NativeRunner).
	classes do: [:each | self assert: each isConcrete]! !

!NativeRunnerTest methodsFor: 'tests'!
testName
	"The short name of a runner comes from the name of its class; the abstract one keeps its full name."
	self assert: NativeRunner new name equals: 'NativeRunner'! !

!NativeRunnerTest methodsFor: 'tests'!
testAbstractCannotExecute
	"The abstract runner does not execute, and answers an error response when asked."
	| method response |
	self deny: NativeRunner new canExecute.
	method := NativeMethod selector: #answer class: Object language: #cobol code: 'DISPLAY 42.'.
	response := (NativeRunner new language: #cobol; yourself) execute: method input: nil.
	self deny: response ok.
	self assert: response runner equals: 'NativeRunner'! !

!NativeRunnerTest methodsFor: 'tests'!
testRunNil
	"Running nil answers an error response with the name of the runner; no program is started."
	| response |
	response := self abstractRunner run: nil.
	self deny: response ok.
	self assert: response errorText equals: 'nothing to run: the text is nil'.
	self assert: response runner equals: 'NativeRunner'! !

!NativeRunnerTest methodsFor: 'tests'!
testRunCatchesChannelProblems
	"A channel that fails, or that answers something that is not a response, becomes an error response."
	| runner response |
	runner := self abstractRunner.
	runner channel: Object new.
	response := runner run: 'anything'.
	self deny: response ok.
	self assert: response runner equals: 'NativeRunner'.
	self should: [runner run: 'anything' then: nil] raise: Error! !

!NativeRunnerTest methodsFor: 'tests'!
testRunThroughGivenChannel
	"run:through: uses the channel it is given and hands the text over prepared; the abstract runner refines nothing."
	| runner response fake |
	fake := NativeRunnerTestChannel new.
	runner := self abstractRunner.
	response := runner run: 'print(1)' through: fake.
	self assert: fake received equals: 'print(1)'.
	self assert: response ok.
	self assert: response runner equals: 'NativeRunner'.
	self assert: response printed isNil.
	self assert: (response text includesSubString: '7')! !

!NativeRunnerTest methodsFor: 'tests'!
testSerialize
	"A Dictionary becomes a JSON object with its keys in alphabetical order; every basic kind has its JSON form."
	| dictionary |
	dictionary := Dictionary new.
	dictionary at: 'name' put: 'Ana'; at: 'age' put: 30; at: #tags put: {'a'. 1.5. true. false. nil}.
	self
		assert: (NativeMethodBridge serialize: dictionary)
		equals: '{"age":30,"name":"Ana","tags":["a",1.5,true,false,null]}'.
	self assert: (NativeMethodBridge serialize: -7) equals: '-7'.
	self assert: (NativeMethodBridge serialize: #()) equals: '[]'.
	self assert: (NativeMethodBridge serialize: Dictionary new) equals: '{}'! !

!NativeRunnerTest methodsFor: 'tests'!
testSerializeSpecialCharacters
	"Quotes, backslashes, line ends and characters outside plain ASCII are written in their backslash forms."
	| text |
	text := String streamContents: [:stream |
		stream nextPutAll: 'a"b\c'; nextPut: (Character codePoint: 10); nextPut: (Character codePoint: 233)].
	self assert: (NativeMethodBridge serialize: text) equals: '"a\"b\\c\n\u00E9"'.
	self
		assert: (NativeMethodBridge serialize: (Character codePoint: 16r1F600) asString)
		equals: '"\uD83D\uDE00"'! !

!NativeRunnerTest methodsFor: 'tests'!
testRoundTrip
	"With the JSON package in the image: writing an object as JSON and reading it back gives the same values,
	accents and emoji included. Without the package there is nothing to check."
	| accented original copy |
	(Smalltalk includesKey: #Json) ifFalse: [^self].
	accented := String streamContents: [:stream |
		stream nextPutAll: 'cora'; nextPut: (Character codePoint: 231); nextPut: (Character codePoint: 227); nextPut: $o].
	original := Dictionary new.
	original at: 'word' put: accented; at: 'numbers' put: {0. 12345678901234567890. -3.25}.
	original at: 'face' put: (Character codePoint: 16r1F600) asString.
	original at: 'inner' put: (Dictionary new at: 'ok' put: true; yourself).
	copy := NativeMethodBridge deserialize: (NativeMethodBridge serialize: original).
	self assert: (copy at: 'word') equals: accented.
	self assert: (copy at: 'numbers') asArray equals: {0. 12345678901234567890. -3.25}.
	self assert: (copy at: 'face') size equals: 1.
	self assert: (copy at: 'face') first codePoint equals: 16r1F600.
	self assert: ((copy at: 'inner') at: 'ok') equals: true! !

!NativeRunnerTest methodsFor: 'tests'!
testWriteReadTempFile
	"A text written to a temporary file comes back equal, accents included, and reading it deletes the file."
	| path text |
	text := 'hello from the image ', (Character codePoint: 233) asString.
	path := NativeMethodBridge writeToTempFile: text extension: 'txt'.
	self assert: path asFileEntry exists.
	self assert: (path endsWith: '.txt').
	self assert: (NativeMethodBridge readTempFile: path) equals: text.
	self deny: path asFileEntry exists.
	self assert: (NativeMethodBridge bytesOfFile: path) isEmpty! !

!NativeRunnerTest methodsFor: 'tests'!
testPlatformNames
	"The file endings follow the machine."
	NativeMethodBridge isWindows
		ifTrue: [
			self assert: NativeMethodBridge scriptExtension equals: 'bat'.
			self assert: NativeMethodBridge libraryExtension equals: 'dll'.
			self assert: NativeMethodBridge executableSuffix equals: '.exe'.
			self deny: NativeChannel canFork]
		ifFalse: [
			self assert: NativeMethodBridge scriptExtension equals: 'sh'.
			self assert: NativeMethodBridge libraryExtension equals: 'so'.
			self assert: NativeMethodBridge executableSuffix equals: '']! !


!classDefinition: #NativeFunctionTest category: #'Legatus-Test'!
TestCase subclass: #NativeFunctionTest
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Legatus-Test'!
!classDefinition: 'NativeFunctionTest class' category: #'Legatus-Test'!
NativeFunctionTest class
	instanceVariableNames: ''!

!NativeFunctionTest commentStamp: '' prior: 0!
Testes do NativeFunction. Os que compilam precisam de gcc e do runner de C (Legatus-C) na imagem; os que carregam precisam do FFI. Sem eles o teste passa sem fazer nada e diz por quê no Transcript: no Windows das máquinas da casa não há gcc.!

!NativeFunctionTest methodsFor: 'support'!
hasGcc
	"Answer whether gcc and the C runner are here; say in the Transcript when they are not."
	((NativeRunner forLanguage: #c) notNil and: [([NativeChannel find: 'gcc'] on: Error do: [:e | nil]) notNil])
		ifTrue: [^true].
	Transcript newLine; show: 'NativeFunctionTest>>', testSelector asString, ' skipped: no gcc or no Legatus-C in the image'.
	^false! !

!NativeFunctionTest methodsFor: 'support'!
hasFFI
	"Answer whether the FFI package is loaded; say in the Transcript when it is not."
	NativeFunction canCall ifTrue: [^true].
	Transcript newLine; show: 'NativeFunctionTest>>', testSelector asString, ' skipped: FFI package not loaded'.
	^false! !

!NativeFunctionTest methodsFor: 'support'!
sumSource
	"A C function that adds n doubles."
	^'double sum_doubles(double* a, int n) { double t = 0; for (int i = 0; i < n; i++) t += a[i]; return t; }'! !

!NativeFunctionTest methodsFor: 'support'!
sumFunction
	"The sum function with its tests."
	^NativeFunction
		named: #sum_doubles returning: #double arguments: #(#'double*' #int32)
		source: self sumSource
		test: 'assert(sum_doubles((double[]){1.5, 2.5}, 2) == 4.0); assert(sum_doubles((double[]){}, 0) == 0.0);'! !

!NativeFunctionTest methodsFor: 'support'!
doubles: aCollection
	"Answer the numbers as the bytes of a C array of doubles."
	| bytes |
	bytes := ByteArray new: aCollection size * 8.
	aCollection withIndexDo: [:each :i | bytes doubleAt: (i - 1) * 8 + 1 put: each asFloat].
	^bytes! !

!NativeFunctionTest methodsFor: 'tests'!
testStartsAsSource
	"A new function is text in a C method without sanitizers (the library the image loads must be plain), not loaded, not safe to load."
	| f |
	f := self sumFunction.
	self assert: f status equals: #source.
	self assert: f symbol equals: #sum_doubles.
	self assert: f returnType equals: #double.
	self assert: f argumentTypes equals: #(#'double*' #int32).
	self assert: f sourceCode equals: self sumSource.
	self assert: f method language equals: #c.
	self deny: f method sanitizers.
	self deny: f isLoaded.
	self deny: f isSafeToLoad.
	self assert: f printString equals: 'NativeFunction(sum_doubles [double(double*, int32), source])'! !

!NativeFunctionTest methodsFor: 'tests'!
testRefusesUntested
	"A compiled function with no tests is not loaded unless somebody allows it; the reason is said."
	| f |
	f := NativeFunction named: #one returning: #int32 arguments: #() source: 'int one(void) { return 1; }'.
	f method storeCompiled: #[1 2 3].
	self deny: f isSafeToLoad.
	f load.
	self deny: f isLoaded.
	self assert: (f lastError includesSubString: 'no tests').
	f allowUntested: true.
	self assert: f isSafeToLoad! !

!NativeFunctionTest methodsFor: 'tests'!
testRefusesFailedTests
	"A function whose tests failed is never loaded, even when untested ones are allowed."
	| f |
	f := self sumFunction.
	f method storeCompiled: #[1 2 3]; failTestWith: 'the sanitizer said no'.
	f allowUntested: true.
	self deny: f isSafeToLoad.
	f load.
	self deny: f isLoaded.
	self assert: (f lastError includesSubString: 'tests did not pass').
	self assert: (f lastError includesSubString: 'the sanitizer said no')! !

!NativeFunctionTest methodsFor: 'tests'!
testTypeNames
	"Type names are the FFI ones; a * at the end makes a pointer; an unknown name is an Error."
	| t |
	self hasFFI ifFalse: [^self].
	t := NativeFunction externalTypeNamed: #double.
	self assert: t equals: (Smalltalk at: #ExternalType) double.
	self deny: t isPointerType.
	t := NativeFunction externalTypeNamed: #'double*'.
	self assert: t isPointerType.
	self assert: (NativeFunction externalTypeNamed: 'char *') isPointerType.
	self assert: (NativeFunction externalTypeNamed: #void) equals: (Smalltalk at: #ExternalType) void.
	self should: [NativeFunction externalTypeNamed: #nonsense] raise: Error! !

!NativeFunctionTest methodsFor: 'tests'!
testSumDoublesInProcess
	"The proof: C compiled to a shared library, loaded into the image, called through the FFI, answering what Smalltalk answers."
	| f numbers |
	(self hasGcc and: [self hasFFI]) ifFalse: [^self].
	f := self sumFunction.
	f compile.
	self assert: f status equals: #tested.
	f load.
	self assert: f isLoaded.
	self assert: f status equals: #loaded.
	self assert: f libraryPath asFileEntry exists.
	numbers := (1 to: 1000) collect: [:i | i / 4].
	self assert: (f invokeWithArguments: {self doubles: numbers. numbers size}) equals: (numbers inject: 0 into: [:a :b | a + b]) asFloat.
	self assert: (f value: (self doubles: #(1.5 2.5)) value: 2) equals: 4.0.
	self assert: (f value: (self doubles: #()) value: 0) equals: 0.0! !

!NativeFunctionTest methodsFor: 'tests'!
testSanitizerBlocksBadMemory
	"C that writes past the end of an array is caught by the sanitizers in the test program, outside the image,
	and the function is refused before any library is loaded. The image goes on."
	| f |
	(self hasGcc and: [self hasFFI]) ifFalse: [^self].
	f := NativeFunction
		named: #overflow returning: #int32 arguments: #(#int32)
		source: 'int overflow(int n) { int a[4]; for (int i = 0; i <= n; i++) a[i] = i; return a[0]; }'
		test: 'assert(overflow(4) == 0);'.
	f compile.
	self assert: f status equals: #testFailed.
	self assert: (f lastError includesSubString: 'AddressSanitizer').
	f load.
	self deny: f isLoaded.
	self assert: f libraryPath isNil.
	self assert: 1 + 1 equals: 2! !

!NativeFunctionTest methodsFor: 'tests'!
testEachLoadWritesANewFile
	"The FFI of Cuis does not unload a library, so a load never writes over a file that may be in the process."
	| f first |
	(self hasGcc and: [self hasFFI]) ifFalse: [^self].
	f := self sumFunction.
	f load.
	first := f libraryPath.
	self assert: f isLoaded.
	f unload.
	self deny: f isLoaded.
	f load.
	self assert: f isLoaded.
	self deny: f libraryPath = first.
	self assert: first asFileEntry exists.
	self assert: (f value: (self doubles: #(2 3)) value: 2) equals: 5.0! !
