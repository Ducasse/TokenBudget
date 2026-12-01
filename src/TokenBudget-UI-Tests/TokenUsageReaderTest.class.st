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
TokenUsageReaderTest >> readJson: aString [

	| file |
	file := FileSystem memory / 'token-usage.json'.
	file writeStreamDo: [ :stream | stream nextPutAll: aString ].
	^ TokenUsageReader fromFile: file
]

{ #category : 'tests' }
TokenUsageReaderTest >> testInvalidJsonIsNotAvailable [

	self deny: (self readJson: 'not json') isAvailable
]

{ #category : 'tests' }
TokenUsageReaderTest >> testMissingFileIsNotAvailable [

	self deny: (TokenUsageReader fromFile: FileSystem memory / 'missing.json') isAvailable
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
