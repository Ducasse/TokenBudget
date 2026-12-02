"
I read what Claude Code reports about its rate limits from a capture file: the weekly consumption and reset (`weekConsumed`, `weekResetAt`), the five-hour session consumption and reset (`sessionConsumed`, `sessionResetAt`) and when it was captured (`capturedAt`).
The file is a JSON object holding the `rate_limits` that Claude Code gives to its status line command, percents from 0 to 100 and moments in epoch seconds, written by that command.
From the history of the captures, appended by the same command next to the file (`token-usage-history.jsonl`, see `historyFileOf:`), I also estimate the `sessionShare`: the weekly percents that one full session burns.

## Examples

```
TokenConsumerPresenter exampleRun
```

## Design Rationale

- Pharo cannot read the status line input of Claude Code, so a capture file bridges both; I only read it.
- Each part can be missing (no subscription, no request yet in the session, window already reset): I leave it nil instead of failing, and `isAvailable` tells whether anything was read. A missing or invalid file gives an empty reader.
- The session share is the sum of what the week counter moved over the sum of what the session counter moved, within each session window (same session and week resets), so that a reset never counts as a move. Below 20 session percents seen (`minimumSessionMoved`), the rounding of the counters makes it rough: I still give it, so that hours of work can be shown from the first sessions of a week, and `isSessionShareRough` tells it. When either counter did not move, I give none.
- My entry point is `fromFile:`, not `readFrom:`, which `Object class` already defines to evaluate Smalltalk source.

## Usage

`TokenConsumerPresenter` creates me with `fromFile:` on the profile `usageFile` when the profile has `autoFill`, and gives me to `TokenProfile>>updateFromUsage:`. I am used once and dropped.
"
Class {
	#name : 'TokenUsageReader',
	#superclass : 'Object',
	#instVars : [
		'weekConsumed',
		'weekResetAt',
		'sessionConsumed',
		'sessionResetAt',
		'capturedAt',
		'sessionShare',
		'sessionShareIsRough'
	],
	#category : 'TokenBudget-UI',
	#package : 'TokenBudget-UI'
}

{ #category : 'instance creation' }
TokenUsageReader class >> fromFile: aFileReference [
	"Answer a reader filled from the capture of Claude Code rate limits in aFileReference; it is empty when the file is missing or unreadable."

	^ self new
		  readFile: aFileReference;
		  yourself
]

{ #category : 'accessing' }
TokenUsageReader class >> historyFileOf: aFileReference [
	"Answer the file where the status line appends every capture written to aFileReference: token-usage-history.jsonl next to token-usage.json."

	^ aFileReference parent / (aFileReference basenameWithoutExtension , '-history.jsonl')
]

{ #category : 'defaults' }
TokenUsageReader class >> minimumSessionMoved [
	"Answer how many session percents must have been seen used for the session share to be precise: below, the rounding of the counters makes it rough."

	^ 20
]

{ #category : 'accessing' }
TokenUsageReader >> capturedAt [

	^ capturedAt
]

{ #category : 'private' }
TokenUsageReader >> dateAndTimeFrom: epochSeconds [

	^ DateAndTime fromUnixTime: epochSeconds truncated
]

{ #category : 'private' }
TokenUsageReader >> estimateSessionShareFrom: someCaptures [
	"Estimate the weekly percents that one full session burns, from how much the week and the session counters moved together within each session window of someCaptures. The estimate is rough when the session counters moved less than minimumSessionMoved; there is none when either counter did not move."

	| windows sessionMoved weekMoved |
	windows := (someCaptures select: [ :each | each isComplete ]) groupedBy: [ :each |
		           {
			           (each sessionResetAt asUnixTime // 60).
			           (each weekResetAt asUnixTime // 60) } ].
	sessionMoved := 0.
	weekMoved := 0.
	windows do: [ :captures |
		sessionMoved := sessionMoved + (captures last sessionConsumed - captures first sessionConsumed).
		weekMoved := weekMoved + (captures last weekConsumed - captures first weekConsumed) ].
	(sessionMoved > 0 and: [ weekMoved > 0 ]) ifFalse: [ ^ self ].
	sessionShare := weekMoved * 100 / sessionMoved.
	sessionShareIsRough := sessionMoved < self class minimumSessionMoved
]

{ #category : 'testing' }
TokenUsageReader >> isAvailable [
	"Answer whether Claude Code reported at least one of the two limits."

	^ weekConsumed isNotNil or: [ sessionConsumed isNotNil ]
]

{ #category : 'testing' }
TokenUsageReader >> isComplete [
	"Answer whether both limits and their resets were read."

	^ {
		  weekConsumed.
		  weekResetAt.
		  sessionConsumed.
		  sessionResetAt } allSatisfy: [ :each | each isNotNil ]
]

{ #category : 'testing' }
TokenUsageReader >> isSessionShareRough [
	"Answer whether the session share was estimated from too few session percents to be precise."

	^ sessionShareIsRough ifNil: [ false ]
]

{ #category : 'private' }
TokenUsageReader >> jsonIn: aString [
	"Answer the JSON object in aString, or nil when it is not one."

	| json |
	json := [ STONJSON fromString: aString ]
		        on: Error
		        do: [ ^ nil ].
	json isDictionary ifFalse: [ ^ nil ].
	^ json
]

{ #category : 'reading' }
TokenUsageReader >> readCapture: aDictionary [
	"Fill me from aDictionary, one capture of the rate limits."

	aDictionary at: 'captured_at' ifPresent: [ :seconds | capturedAt := self dateAndTimeFrom: seconds ].
	aDictionary at: 'rate_limits' ifPresent: [ :limits |
		self window: 'seven_day' in: limits do: [ :percent :reset | self week: percent resetAt: reset ].
		self window: 'five_hour' in: limits do: [ :percent :reset | self session: percent resetAt: reset ] ]
]

{ #category : 'reading' }
TokenUsageReader >> readFile: aFileReference [
	"Fill me from aFileReference, a JSON object with the `rate_limits` given by Claude Code to its status line and an optional `captured_at`, both in epoch seconds, and estimate the session share from the history file next to it. Missing parts stay nil."

	aFileReference exists ifTrue: [ (self jsonIn: aFileReference contents) ifNotNil: [ :json | self readCapture: json ] ].
	self readHistory: (self class historyFileOf: aFileReference)
]

{ #category : 'reading' }
TokenUsageReader >> readHistory: aFileReference [
	"Estimate the session share from aFileReference, the captures appended one per line, oldest first."

	| captures |
	aFileReference exists ifFalse: [ ^ self ].
	captures := aFileReference contents lines collect: [ :line | self jsonIn: line ] thenSelect: [ :json | json isNotNil ].
	self estimateSessionShareFrom: (captures collect: [ :json |
		 self class new
			 readCapture: json;
			 yourself ])
]

{ #category : 'accessing' }
TokenUsageReader >> roughSessionShare: aPercent [
	"Set a session share estimated from too few session percents to be precise."

	sessionShare := aPercent.
	sessionShareIsRough := true
]

{ #category : 'accessing' }
TokenUsageReader >> session: aPercent resetAt: aDateAndTime [

	sessionConsumed := aPercent.
	sessionResetAt := aDateAndTime
]

{ #category : 'accessing' }
TokenUsageReader >> sessionConsumed [

	^ sessionConsumed
]

{ #category : 'accessing' }
TokenUsageReader >> sessionResetAt [

	^ sessionResetAt
]

{ #category : 'accessing' }
TokenUsageReader >> sessionShare [

	^ sessionShare
]

{ #category : 'accessing' }
TokenUsageReader >> sessionShare: aPercent [

	sessionShare := aPercent.
	sessionShareIsRough := false
]

{ #category : 'accessing' }
TokenUsageReader >> week: aPercent resetAt: aDateAndTime [

	weekConsumed := aPercent.
	weekResetAt := aDateAndTime
]

{ #category : 'accessing' }
TokenUsageReader >> weekConsumed [

	^ weekConsumed
]

{ #category : 'accessing' }
TokenUsageReader >> weekResetAt [

	^ weekResetAt
]

{ #category : 'private' }
TokenUsageReader >> window: aKey in: aDictionary do: aBlock [

	| window |
	window := aDictionary at: aKey ifAbsent: [ ^ self ].
	window isDictionary ifFalse: [ ^ self ].
	aBlock
		value: (window at: 'used_percentage' ifAbsent: [ ^ self ])
		value: (window at: 'resets_at' ifPresent: [ :seconds | self dateAndTimeFrom: seconds ])
]
