"
I read what Claude Code reports about its rate limits from a capture file: the weekly consumption and reset (`weekConsumed`, `weekResetAt`), the five-hour session consumption and reset (`sessionConsumed`, `sessionResetAt`) and when it was captured (`capturedAt`).
The file is a JSON object holding the `rate_limits` that Claude Code gives to its status line command, percents from 0 to 100 and moments in epoch seconds, written by that command.

## Examples

```
TokenConsumerPresenter exampleRun
```

## Design Rationale

- Pharo cannot read the status line input of Claude Code, so a capture file bridges both; I only read it.
- Each part can be missing (no subscription, no request yet in the session, window already reset): I leave it nil instead of failing, and `isAvailable` tells whether anything was read. A missing or invalid file gives an empty reader.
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
		'capturedAt'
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
TokenUsageReader >> capturedAt [

	^ capturedAt
]

{ #category : 'private' }
TokenUsageReader >> dateAndTimeFrom: epochSeconds [

	^ DateAndTime fromUnixTime: epochSeconds truncated
]

{ #category : 'testing' }
TokenUsageReader >> isAvailable [
	"Answer whether Claude Code reported at least one of the two limits."

	^ weekConsumed isNotNil or: [ sessionConsumed isNotNil ]
]

{ #category : 'reading' }
TokenUsageReader >> readFile: aFileReference [
	"Fill me from aFileReference, a JSON object with the `rate_limits` given by Claude Code to its status line and an optional `captured_at`, both in epoch seconds. Missing parts stay nil."

	| json |
	aFileReference exists ifFalse: [ ^ self ].
	json := [ STONJSON fromString: aFileReference contents ]
		        on: Error
		        do: [ ^ self ].
	json isDictionary ifFalse: [ ^ self ].
	json at: 'captured_at' ifPresent: [ :seconds | capturedAt := self dateAndTimeFrom: seconds ].
	json at: 'rate_limits' ifPresent: [ :limits |
		self window: 'seven_day' in: limits do: [ :percent :reset | self week: percent resetAt: reset ].
		self window: 'five_hour' in: limits do: [ :percent :reset | self session: percent resetAt: reset ] ]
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
