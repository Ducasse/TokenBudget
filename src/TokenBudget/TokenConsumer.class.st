"
I plan the use of a weekly token limit, such as the weekly limit of an AI assistant, so that it is fully burnt when it resets.
I know how much of the current session (`sessionConsumed`) and of the week (`weekConsumed`) is used, in percents, and when each one resets (`sessionResetAt`, `weekResetAt`).
`planFrom:` spreads the weekly percents left over the days until the weekly reset, counting only the hours outside a daily inactive period (by default the night, from 22:00 to 8:00); `planStringAt:` gives that plan as text, after the state of the session and of the week.

## Examples

```
TokenConsumer examplePlanNow
```

## Design Rationale

- Everything is in percents, as the usage screen of the assistant shows them. Session and week percents measure two different limits, so I never add or compare them: the session is only reported.
- Each day gets a share of the weekly percents left proportional to its active hours before the weekly reset, so today and the reset day, which are partial, get less than the full days in between, and the night gets nothing. `inactiveFrom:for:` changes the inactive period and `alwaysActive` removes it.
- The queries take the current moment as an argument (`planFrom:`, `planStringAt:`) instead of reading the clock, so the answers are reproducible.
- Unlike `TokenBudgetPlanner`, I need no burn rate: I tell how much to burn each day, not when to start.

## Usage

The user creates me with `session:week:sessionResetAt:weekResetAt:`, or passes nil as the weekly reset and sends `weekResetsEvery: #Monday at: '21:00'`, then asks me `planStringAt: DateAndTime now`. I am mutable: update `session:` and `week:` after looking at the usage again, and ask for a new plan.

## Invariants and Assumptions

- The weekly reset is in the future of the moment given to `planFrom:`; otherwise the plan is empty.
- When a consumption exceeds 100, what remains is 0.
- The inactive period lasts less than a day. When no active hour is left before the weekly reset, every day of the plan gets 0.
"
Class {
	#name : 'TokenConsumer',
	#superclass : 'Object',
	#instVars : [
		'sessionConsumed',
		'weekConsumed',
		'sessionResetAt',
		'weekResetAt',
		'inactiveStart',
		'inactiveLength'
	],
	#category : 'TokenBudget',
	#package : 'TokenBudget'
}

{ #category : 'examples' }
TokenConsumer class >> examplePlanNow [
	"Shows, in an inspector, the weekly percents to burn each day from now until the weekly reset."

	<example>
	^ (self instanceMidWeek planStringAt: DateAndTime now) inspect
]

{ #category : 'instances' }
TokenConsumer class >> floPlan [
	"self floPlan"
	| consumer |
	consumer := TokenConsumer
        session: 10                 "current session: 25% used"
        week: 2                    "this week: 72% used"
        sessionResetAt: (DateAndTime fromString: '2026-12-01T12:00:00+01:00')
        weekResetAt: nil.
	consumer weekResetsEvery: #Monday at: '21:00'.
	consumer inactiveFrom: '23:00' for: 9 hours.    "night 23:00-08:00; omit for the default 22:00-08:00"
	^ consumer planStringAt: (DateAndTime fromString: '2026-12-01T09:30:00+01:00')
]

{ #category : 'instances' }
TokenConsumer class >> instanceMidWeek [
	"40 percent of the current session and 50 percent of the week are used, the session resets in 3 hours and the week every Monday at 21:00."

	<sampleInstance>
	^ (self
		   session: 40
		   week: 50
		   sessionResetAt: DateAndTime now + 3 hours
		   weekResetAt: nil)
		  weekResetsEvery: #Monday at: '21:00';
		  yourself
]

{ #category : 'private' }
TokenConsumer class >> midnightAfter: aDateAndTime [
	"Answer the start of the day following aDateAndTime, in the offset of aDateAndTime."

	| next |
	next := aDateAndTime asDate addDays: 1.
	^ DateAndTime
		  year: next year
		  month: next monthIndex
		  day: next dayOfMonth
		  hour: 0
		  minute: 0
		  second: 0
		  offset: aDateAndTime offset
]

{ #category : 'instance creation' }
TokenConsumer class >> session: aSessionPercent week: aWeekPercent sessionResetAt: aSessionReset weekResetAt: aWeekReset [

	^ self new
		  session: aSessionPercent;
		  week: aWeekPercent;
		  sessionResetAt: aSessionReset;
		  weekResetAt: aWeekReset;
		  yourself
]

{ #category : 'computing' }
TokenConsumer >> activeSecondsFrom: aStart to: anEnd [
	"Answer the seconds between aStart and anEnd, both in the same day, outside the inactive periods: the one starting that day and the one starting the day before and possibly running over midnight."

	| dayStart inactive |
	dayStart := (self class midnightAfter: aStart) - 1 day.
	inactive := #( -1 0 ) inject: 0 into: [ :sum :shift |
		            | periodStart periodEnd |
		            periodStart := dayStart + shift days + inactiveStart asDuration.
		            periodEnd := periodStart + inactiveLength.
		            sum + (((anEnd min: periodEnd) - (aStart max: periodStart)) asSeconds max: 0) ].
	^ (anEnd - aStart) asSeconds - inactive
]

{ #category : 'configuring' }
TokenConsumer >> alwaysActive [
	"Remove the daily inactive period: every hour until the weekly reset counts."

	inactiveLength := Duration zero
]

{ #category : 'testing' }
TokenConsumer >> hasSession [
	"Answer whether the consumption of the current session is known: it is optional."

	^ sessionConsumed isNotNil
]

{ #category : 'configuring' }
TokenConsumer >> inactiveFrom: aTimeString for: aDuration [
	"Set the daily period without consumption, such as the night: it starts at aTimeString (e.g. '22:00') and lasts aDuration (less than a day), possibly over midnight."

	inactiveStart := Time fromString: aTimeString.
	inactiveLength := aDuration
]

{ #category : 'accessing' }
TokenConsumer >> inactiveLength [

	^ inactiveLength
]

{ #category : 'accessing' }
TokenConsumer >> inactiveStart [

	^ inactiveStart
]

{ #category : 'initialization' }
TokenConsumer >> initialize [

	super initialize.
	self inactiveFrom: '22:00' for: 10 hours
]

{ #category : 'computing' }
TokenConsumer >> planFrom: aDateAndTime [
	"Answer, for each day from aDateAndTime until the weekly reset, the association of its date with the weekly percents to burn that day so that nothing is left at the reset. Each day gets a share proportional to its active hours (outside the inactive period) before the reset."

	| slices totalSeconds start |
	slices := OrderedCollection new.
	start := aDateAndTime.
	[ start < weekResetAt ] whileTrue: [
		| end |
		end := (self class midnightAfter: start) min: weekResetAt.
		slices add: (Date year: start year month: start month day: start dayOfMonth) -> (self activeSecondsFrom: start to: end).
		start := end ].
	totalSeconds := slices inject: 0 into: [ :sum :each | sum + each value ].
	totalSeconds isZero ifTrue: [ ^ slices collect: [ :each | each key -> 0 ] ].
	^ slices collect: [ :each | each key -> (self weekRemaining * each value / totalSeconds) ]
]

{ #category : 'printing' }
TokenConsumer >> planStringAt: aDateAndTime [
	"Answer the plan from aDateAndTime as text: the session state when known, the week state, then one line per day with the percents to burn and the weekly consumption to reach at its end."

	^ String streamContents: [ :stream |
		  stream nextPutAll: self summaryString.
		  self printPlanFrom: aDateAndTime on: stream ]
]

{ #category : 'private' }
TokenConsumer >> printDayOf: aDateOrDateAndTime on: aStream [

	| date |
	date := aDateOrDateAndTime asDate.
	aStream
		nextPutAll: date dayOfWeekName;
		space.
	date printOn: aStream format: #( 3 2 1 $- 1 1 2 )
]

{ #category : 'printing' }
TokenConsumer >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPutAll: '(session ';
		print: sessionConsumed;
		nextPutAll: '%, week ';
		print: weekConsumed;
		nextPutAll: '%)'
]

{ #category : 'private' }
TokenConsumer >> printPercent: aNumber on: aStream [
	"Print aNumber rounded to one decimal, without decimals when it is whole."

	| rounded |
	rounded := (aNumber * 10) rounded / 10.
	rounded isInteger
		ifTrue: [ aStream print: rounded ]
		ifFalse: [ aStream nextPutAll: (rounded printShowingDecimalPlaces: 1) ]
]

{ #category : 'private' }
TokenConsumer >> printPlanFrom: aDateAndTime on: aStream [

	| reached |
	reached := weekConsumed.
	(self planFrom: aDateAndTime) do: [ :each |
		reached := reached + each value.
		aStream cr.
		self printDayOf: each key on: aStream.
		aStream
			nextPutAll: ': burn ';
			nextPutAll: (each value printShowingDecimalPlaces: 1);
			nextPutAll: '% (week at ';
			nextPutAll: (reached printShowingDecimalPlaces: 1);
			nextPutAll: '%)' ]
]

{ #category : 'private' }
TokenConsumer >> printSessionOn: aStream [

	aStream nextPutAll: 'Session: '.
	self printPercent: self sessionRemaining on: aStream.
	aStream nextPutAll: '% left'.
	sessionResetAt ifNotNil: [
		aStream nextPutAll: ', resets at '.
		sessionResetAt asTime print24: true showSeconds: false on: aStream ].
	aStream nextPut: $.
]

{ #category : 'private' }
TokenConsumer >> printWeekOn: aStream [

	aStream nextPutAll: 'Week: '.
	self printPercent: self weekRemaining on: aStream.
	aStream nextPutAll: '% left, resets on '.
	self printDayOf: weekResetAt on: aStream.
	aStream nextPutAll: ' at '.
	weekResetAt asTime print24: true showSeconds: false on: aStream.
	aStream nextPut: $.
]

{ #category : 'accessing' }
TokenConsumer >> session: aPercent [

	sessionConsumed := aPercent
]

{ #category : 'accessing' }
TokenConsumer >> sessionConsumed [

	^ sessionConsumed
]

{ #category : 'computing' }
TokenConsumer >> sessionRemaining [
	"Answer the percents of the current session still usable before the session reset."

	^ 100 - sessionConsumed max: 0
]

{ #category : 'accessing' }
TokenConsumer >> sessionResetAt [

	^ sessionResetAt
]

{ #category : 'accessing' }
TokenConsumer >> sessionResetAt: aDateAndTime [

	sessionResetAt := aDateAndTime
]

{ #category : 'printing' }
TokenConsumer >> summaryString [
	"Answer the state of the session, when known, and of the week, without the daily plan."

	^ String streamContents: [ :stream |
		  self hasSession ifTrue: [
			  self printSessionOn: stream.
			  stream cr ].
		  self printWeekOn: stream ]
]

{ #category : 'accessing' }
TokenConsumer >> week: aPercent [

	weekConsumed := aPercent
]

{ #category : 'accessing' }
TokenConsumer >> weekConsumed [

	^ weekConsumed
]

{ #category : 'computing' }
TokenConsumer >> weekRemaining [
	"Answer the percents of the weekly limit still usable before the weekly reset."

	^ 100 - weekConsumed max: 0
]

{ #category : 'accessing' }
TokenConsumer >> weekResetAt [

	^ weekResetAt
]

{ #category : 'accessing' }
TokenConsumer >> weekResetAt: aDateAndTime [

	weekResetAt := aDateAndTime
]

{ #category : 'accessing' }
TokenConsumer >> weekResetsEvery: aDayName at: aTimeString [
	"Set the weekly reset to the next aDayName (e.g. #Monday) at aTimeString (e.g. '21:00'), local time."

	self weekResetsEvery: aDayName at: aTimeString after: DateAndTime now
]

{ #category : 'accessing' }
TokenConsumer >> weekResetsEvery: aDayName at: aTimeString after: aDateAndTime [
	"Set the weekly reset to the first aDayName (e.g. #Monday) at aTimeString (e.g. '21:00') after aDateAndTime."

	weekResetAt := TokenBudgetPlanner nextReset: aDayName at: (Time fromString: aTimeString) after: aDateAndTime
]
