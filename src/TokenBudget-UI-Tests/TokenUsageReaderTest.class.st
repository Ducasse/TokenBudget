"
I check that a `TokenUsageReader` reads the rate limits captured from Claude Code in a memory file, and stays empty for missing parts, a missing file or an invalid one.
"
Class {
	#name : 'TokenUsageReaderTest',
	#superclass : 'TestCase',
	#category : 'TokenBudget-UI-Tests',
	#package : 'TokenBudget-UI-Tests'
}

{ #category : 'running' }
TokenUsageReaderTest >> fullJson [

	^ '{"captured_at": 1764583200.5, "rate_limits": {"five_hour": {"used_percentage": 23.5, "resets_at": 1764590400}, "seven_day": {"used_percentage": 41.2, "resets_at": 1765141200}}}'
]

{ #category : 'running' }
TokenUsageReaderTest >> line: aSessionPercent week: aWeekPercent sessionResetAt: anEpoch [

	^ String streamContents: [ :stream |
		  stream
			  nextPutAll: '{"captured_at": 1764583200, "rate_limits": {"five_hour": {"used_percentage": ';
			  print: aSessionPercent;
			  nextPutAll: ', "resets_at": ';
			  print: anEpoch;
			  nextPutAll: '}, "seven_day": {"used_percentage": ';
			  print: aWeekPercent;
			  nextPutAll: ', "resets_at": 1765141200}}}' ]
]

{ #category : 'running' }
TokenUsageReaderTest >> readJson: aString [

	| file |
	file := FileSystem memory / 'token-usage.json'.
	file writeStreamDo: [ :stream | stream nextPutAll: aString ].
	^ TokenUsageReader fromFile: file
]

{ #category : 'running' }
TokenUsageReaderTest >> readJson: aString history: someLines [

	| file |
	file := FileSystem memory / 'token-usage.json'.
	file writeStreamDo: [ :stream | stream nextPutAll: aString ].
	file parent / 'token-usage-history.jsonl' writeStreamDo: [ :stream |
		someLines do: [ :each | stream nextPutAll: each ] separatedBy: [ stream lf ] ].
	^ TokenUsageReader fromFile: file
]

{ #category : 'tests - session share' }
TokenUsageReaderTest >> testEstimatesTheSessionShareFromTheHistory [
	"Two sessions: 50 session percents moved the week by 5, then 50 more by 5: a full session is 10 weekly percents."

	self
		assert: (self readJson: self fullJson history: {
			 (self line: 10 week: 20 sessionResetAt: 1764590400).
			 (self line: 60 week: 25 sessionResetAt: 1764590400).
			 (self line: 20 week: 30 sessionResetAt: 1764608400).
			 (self line: 70 week: 35 sessionResetAt: 1764608400) }) sessionShare
		equals: 10
]

{ #category : 'tests' }
TokenUsageReaderTest >> testInvalidJsonIsNotAvailable [

	self deny: (self readJson: 'not json') isAvailable
]

{ #category : 'tests' }
TokenUsageReaderTest >> testMissingFileIsNotAvailable [

	self deny: (TokenUsageReader fromFile: FileSystem memory / 'missing.json') isAvailable
]

{ #category : 'tests - session share' }
TokenUsageReaderTest >> testNoSessionShareWhenTheWeekDidNotMove [

	self assert: (self readJson: self fullJson history: {
		 (self line: 10 week: 20 sessionResetAt: 1764590400).
		 (self line: 15 week: 20 sessionResetAt: 1764590400) }) sessionShare isNil
]

{ #category : 'tests - session share' }
TokenUsageReaderTest >> testNoSessionShareWithoutHistory [

	self assert: (self readJson: self fullJson) sessionShare isNil
]

{ #category : 'tests' }
TokenUsageReaderTest >> testReadsTheCaptureMoment [

	self assert: (self readJson: self fullJson) capturedAt equals: (DateAndTime fromUnixTime: 1764583200)
]

{ #category : 'tests' }
TokenUsageReaderTest >> testReadsTheFullFileAsAvailable [

	self assert: (self readJson: self fullJson) isAvailable
]

{ #category : 'tests' }
TokenUsageReaderTest >> testReadsTheSession [

	| usage |
	usage := self readJson: self fullJson.
	self assert: usage sessionConsumed equals: 23.5.
	self assert: usage sessionResetAt equals: (DateAndTime fromUnixTime: 1764590400)
]

{ #category : 'tests' }
TokenUsageReaderTest >> testReadsTheWeek [

	| usage |
	usage := self readJson: self fullJson.
	self assert: usage weekConsumed equals: 41.2.
	self assert: usage weekResetAt equals: (DateAndTime fromUnixTime: 1765141200)
]

{ #category : 'tests - session share' }
TokenUsageReaderTest >> testRoughSessionShareWithTooFewSessionPercents [
	"5 session percents moved the week by 1: a full session is about 20 weekly percents, but rounding makes it rough."

	| reader |
	reader := self readJson: self fullJson history: {
		          (self line: 10 week: 20 sessionResetAt: 1764590400).
		          (self line: 15 week: 21 sessionResetAt: 1764590400) }.
	self assert: reader sessionShare equals: 20.
	self assert: reader isSessionShareRough
]

{ #category : 'tests - session share' }
TokenUsageReaderTest >> testSessionShareFromEnoughSessionPercentsIsNotRough [

	self deny: (self readJson: self fullJson history: {
		 (self line: 10 week: 20 sessionResetAt: 1764590400).
		 (self line: 60 week: 25 sessionResetAt: 1764590400) }) isSessionShareRough
]

{ #category : 'tests - session share' }
TokenUsageReaderTest >> testSessionShareIgnoresTheChangesAcrossSessions [

	self assert: (self readJson: self fullJson history: {
		 (self line: 10 week: 20 sessionResetAt: 1764590400).
		 (self line: 90 week: 22 sessionResetAt: 1764608400) }) sessionShare isNil
]

{ #category : 'tests - session share' }
TokenUsageReaderTest >> testSessionShareSkipsInvalidLines [

	self
		assert: (self readJson: self fullJson history: {
			 (self line: 10 week: 20 sessionResetAt: 1764590400).
			 'not json'.
			 (self line: 60 week: 25 sessionResetAt: 1764590400) }) sessionShare
		equals: 10
]

{ #category : 'tests' }
TokenUsageReaderTest >> testWithoutFiveHourHasNoSession [

	| usage |
	usage := self readJson: '{"rate_limits": {"seven_day": {"used_percentage": 41.2, "resets_at": 1765141200}}}'.
	self assert: usage sessionConsumed isNil.
	self assert: usage weekConsumed equals: 41.2
]

{ #category : 'tests' }
TokenUsageReaderTest >> testWithoutRateLimitsIsNotAvailable [

	self deny: (self readJson: '{"captured_at": 1764583200}') isAvailable
]
