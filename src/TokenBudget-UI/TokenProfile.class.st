"
I am one saved configuration of the token planner: the weekly reset (`weekResetDay`, `weekResetTime`), the night when no token is used (`nightStart`, `nightHours`), whether to fill the consumption from Claude Code (`autoFill`, `usageFile`), the last consumption entered for the week and the session, and the session share (`sessionShare`: the weekly percents that one full session burns, estimated by Claude Code captures or typed; `isSessionShareRough` tells whether it is a rough estimate).
`consumerAt:` turns me into a `TokenConsumer` for a given moment; `updateFromUsage:` takes what a `TokenUsageReader` read.

## Examples

```
TokenConsumerPresenter exampleRun
```

## Design Rationale

- I keep the weekly reset as a day and a time rather than a moment, so that it stays right week after week without being entered again.
- My values are only strings, numbers, symbols, booleans and a `DateAndTime`, so that STON writes me in a readable preference file.
- I keep the session share across weekly resets: a rough estimate, made from the few captures of a new week, only replaces another rough estimate, never a precise or typed share.
- The session is optional: `consumerAt:` leaves it out when it is unknown or when its reset has passed.

## Usage

A `TokenProfileStore` creates me (`addProfileNamed:`) and keeps me; `TokenConsumerPresenter` fills me from its fields and from Claude Code, then asks me `consumerAt:` to show the plan. I am mutable and live as long as the store saves me.
"
Class {
	#name : 'TokenProfile',
	#superclass : 'Object',
	#instVars : [
		'name',
		'weekResetDay',
		'weekResetTime',
		'nightStart',
		'nightHours',
		'autoFill',
		'usageFile',
		'weekConsumed',
		'sessionConsumed',
		'sessionResetAt',
		'sessionShare',
		'sessionShareIsRough'
	],
	#category : 'TokenBudget-UI',
	#package : 'TokenBudget-UI'
}

{ #category : 'defaults' }
TokenProfile class >> defaultUsageFile [
	"Answer the path of the file where the Claude Code status line copies its rate limits."

	^ (FileLocator home / '.claude' / 'token-usage.json') fullName
]

{ #category : 'instance creation' }
TokenProfile class >> mondayWeeklyReset [
	"Answer a profile like sundayWeeklyReset, but whose week resets on Monday at 21:00."

	^ (self named: 'Monday weekly reset')
		  weekResetsEvery: #Monday at: '21:00';
		  nightFrom: '22:00' hours: 10;
		  autoFill: true;
		  yourself
]

{ #category : 'instance creation' }
TokenProfile class >> named: aString [

	^ self new
		  name: aString;
		  yourself
]

{ #category : 'computing' }
TokenProfile class >> next: aTimeString after: aDateAndTime [
	"Answer the first moment after aDateAndTime at aTimeString (e.g. '12:00'), in the offset of aDateAndTime: today, or tomorrow when already passed."

	| time candidate |
	time := Time fromString: aTimeString.
	candidate := DateAndTime
		             year: aDateAndTime year
		             month: aDateAndTime month
		             day: aDateAndTime dayOfMonth
		             hour: time hour
		             minute: time minute
		             second: time second
		             offset: aDateAndTime offset.
	^ candidate > aDateAndTime
		  ifTrue: [ candidate ]
		  ifFalse: [ candidate + 1 day ]
]

{ #category : 'instance creation' }
TokenProfile class >> sundayWeeklyReset [
	"Answer the default profile: a week resetting on Sunday at 23:00, a night from 22:00 for 10 hours, filled from Claude Code."

	^ (self named: 'Sunday weekly reset')
		  weekResetsEvery: #Sunday at: '23:00';
		  nightFrom: '22:00' hours: 10;
		  autoFill: true;
		  yourself
]

{ #category : 'accessing' }
TokenProfile >> autoFill [

	^ autoFill
]

{ #category : 'accessing' }
TokenProfile >> autoFill: aBoolean [

	autoFill := aBoolean
]

{ #category : 'computing' }
TokenProfile >> consumerAt: aDateAndTime [
	"Answer a TokenConsumer for aDateAndTime from my settings. The session is left out when unknown or already reset."

	| consumer |
	consumer := TokenConsumer
		            session: nil
		            week: weekConsumed
		            sessionResetAt: nil
		            weekResetAt: nil.
	(self hasSessionAt: aDateAndTime) ifTrue: [
		consumer
			session: sessionConsumed;
			sessionResetAt: sessionResetAt ].
	consumer
		weekResetsEvery: weekResetDay at: weekResetTime after: aDateAndTime;
		inactiveFrom: nightStart for: nightHours hours;
		sessionShare: sessionShare.
	^ consumer
]

{ #category : 'testing' }
TokenProfile >> hasSessionAt: aDateAndTime [
	"Answer whether my session consumption still holds at aDateAndTime."

	sessionConsumed ifNil: [ ^ false ].
	^ sessionResetAt isNil or: [ sessionResetAt > aDateAndTime ]
]

{ #category : 'initialization' }
TokenProfile >> initialize [

	super initialize.
	weekResetDay := #Monday.
	weekResetTime := '00:00'.
	nightStart := '22:00'.
	nightHours := 10.
	autoFill := false.
	usageFile := self class defaultUsageFile.
	weekConsumed := 0
]

{ #category : 'testing' }
TokenProfile >> isSessionShareRough [
	"Answer whether the session share is a rough estimate from too few Claude Code captures; profiles saved before it was known answer false."

	^ sessionShareIsRough ifNil: [ false ]
]

{ #category : 'accessing' }
TokenProfile >> name [

	^ name
]

{ #category : 'accessing' }
TokenProfile >> name: aString [

	name := aString
]

{ #category : 'accessing' }
TokenProfile >> nightFrom: aTimeString hours: aNumber [

	nightStart := aTimeString.
	nightHours := aNumber
]

{ #category : 'accessing' }
TokenProfile >> nightHours [

	^ nightHours
]

{ #category : 'accessing' }
TokenProfile >> nightStart [

	^ nightStart
]

{ #category : 'printing' }
TokenProfile >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: name asString;
		nextPut: $)
]

{ #category : 'accessing' }
TokenProfile >> session: aPercent resetAt: aDateAndTime [
	"Set the consumption of the current session; nil as aPercent means unknown."

	sessionConsumed := aPercent.
	sessionResetAt := aDateAndTime
]

{ #category : 'accessing' }
TokenProfile >> sessionConsumed [

	^ sessionConsumed
]

{ #category : 'accessing' }
TokenProfile >> sessionResetAt [

	^ sessionResetAt
]

{ #category : 'accessing' }
TokenProfile >> sessionShare [

	^ sessionShare
]

{ #category : 'accessing' }
TokenProfile >> sessionShare: aPercent [
	"Set the weekly percents that one full session burns, as typed; nil when unknown."

	sessionShare := aPercent.
	sessionShareIsRough := false
]

{ #category : 'computing' }
TokenProfile >> updateFromUsage: aTokenUsageReader [
	"Take what Claude Code reported: the week consumption and reset, the session, and the session share estimated from the history. A rough estimate never replaces a precise or typed share. What it did not report stays as it is."

	| reset |
	aTokenUsageReader weekConsumed ifNotNil: [ :percent | weekConsumed := percent ].
	aTokenUsageReader weekResetAt ifNotNil: [ :resetAt |
		reset := resetAt asLocal.
		weekResetDay := reset dayOfWeekName asSymbol.
		weekResetTime := String streamContents: [ :stream | reset asTime print24: true showSeconds: false on: stream ] ].
	aTokenUsageReader sessionConsumed ifNotNil: [ :percent | self session: percent resetAt: aTokenUsageReader sessionResetAt ].
	aTokenUsageReader sessionShare ifNil: [ ^ self ].
	(aTokenUsageReader isSessionShareRough and: [ sessionShare isNotNil and: [ self isSessionShareRough not ] ]) ifTrue: [ ^ self ].
	sessionShare := aTokenUsageReader sessionShare.
	sessionShareIsRough := aTokenUsageReader isSessionShareRough
]

{ #category : 'accessing' }
TokenProfile >> usageFile [

	^ usageFile
]

{ #category : 'accessing' }
TokenProfile >> usageFile: aPathString [

	usageFile := aPathString
]

{ #category : 'accessing' }
TokenProfile >> week: aPercent [

	weekConsumed := aPercent
]

{ #category : 'accessing' }
TokenProfile >> weekConsumed [

	^ weekConsumed
]

{ #category : 'accessing' }
TokenProfile >> weekResetDay [

	^ weekResetDay
]

{ #category : 'accessing' }
TokenProfile >> weekResetTime [

	^ weekResetTime
]

{ #category : 'accessing' }
TokenProfile >> weekResetsEvery: aDayName at: aTimeString [

	weekResetDay := aDayName asSymbol.
	weekResetTime := aTimeString
]
