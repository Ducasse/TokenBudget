"
I plan the use of a weekly token limit, such as the weekly limit of an AI assistant, so that it is fully burnt when it resets.
I know how much of the current session (`sessionConsumed`) and of the week (`weekConsumed`) is used, in percents, and when each one resets (`sessionResetAt`, `weekResetAt`).
`planFrom:` spreads the weekly percents left over the days until the weekly reset, counting only the hours outside a daily inactive period (by default the night, from 22:00 to 8:00); `planStringAt:` gives that plan as text, after the state of the session and of the week.
When I know the session share (`sessionShare:`, the weekly percents that one full five-hour session burns), no day gets more than its sessions can burn; `latestStartFrom:` gives the last moment from which full sessions still burn the whole week, and `weekMinimumsFrom:` the weekly percents to reach at least by the end of each day, below which the following days cannot burn what is left.
I also measure the pace of the week so far (`paceAt:`, weekly percents per active hour since the week started, a week before the reset): `weekAtPaceFrom:` gives where it leads at the end of each day, and `stuckAtPaceFrom:` the last moment from which, after going on at that pace, full sessions still burn the whole week.
`adviceStringAt:` sums it up in words for the user: a verdict (too late, behind and, with the session share, until when to work more, or on track), then what to do today and tomorrow, in hours of work (`workStringFor:`).

## Examples

```
TokenConsumer examplePlanNow
```

## Design Rationale

- Everything is in percents, as the usage screen of the assistant shows them. Session and week percents measure two different limits: I never add them, and only relate them through the session share, which turns session time into weekly percents.
- Each day gets a share of the weekly percents left proportional to its active hours before the weekly reset, so today and the reset day, which are partial, get less than the full days in between, and the night gets nothing. `inactiveFrom:for:` changes the inactive period and `alwaysActive` removes it.
- With a session share, a day holds its active hours / 5 sessions, as for steady work, and until the session reset the current session only gives what it has left. What a day cannot burn goes to the other days in proportion to their active hours; what none can take is lost (`weekLostFrom:`).
- Hours of work assume full session speed: one session spread over its 5 hours, so an hour of work burns a fifth of the session share. Working faster burns a session sooner and leaves idle time until its reset, which I do not model.
- The pace counts only active hours, like the plan, so that a night or a day off before does not make it look slower than the work itself.
- `latestStartFrom:` and `stuckAtPaceFrom:` bisect to the second (`lastMomentFrom:satisfying:`) instead of solving an equation: the capacity left shrinks with time, but by steps that depend on the night and on the current session.
- The queries take the current moment as an argument (`planFrom:`, `planStringAt:`) instead of reading the clock, so the answers are reproducible.
- Unlike `TokenBudgetPlanner`, I need no burn rate: I tell how much to burn each day, not when to start.

## Usage

The user creates me with `session:week:sessionResetAt:weekResetAt:`, or passes nil as the weekly reset and sends `weekResetsEvery: #Monday at: '21:00'`, sets `sessionShare:` when it is known, then asks me `planStringAt: DateAndTime now`. `TokenProfile>>consumerAt:` creates me that way for `TokenConsumerPresenter`. I am mutable: update `session:` and `week:` after looking at the usage again, and ask for a new plan.

## Invariants and Assumptions

- The weekly reset is in the future of the moment given to `planFrom:`; otherwise the plan is empty.
- When a consumption exceeds 100, what remains is 0.
- The session share is positive, or nil when unknown: then the sessions do not limit the plan, and the latest start and the minimums are nil.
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
		'inactiveLength',
		'sessionShare'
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
	"40 percent of the current session and 50 percent of the week are used, the session resets in 3 hours, the week every Monday at 21:00, and one full session burns 10 percent of the week."

	<sampleInstance>
	^ (self
		   session: 40
		   week: 50
		   sessionResetAt: DateAndTime now + 3 hours
		   weekResetAt: nil)
		  weekResetsEvery: #Monday at: '21:00';
		  sessionShare: 10;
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

{ #category : 'private' }
TokenConsumer class >> wholeSecondFrom: aDateAndTime [
	"Answer the first moment on a whole second from aDateAndTime on."

	aDateAndTime nanoSecond isZero ifTrue: [ ^ aDateAndTime ].
	^ aDateAndTime + (1000000000 - aDateAndTime nanoSecond) nanoSeconds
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

{ #category : 'private' }
TokenConsumer >> activeSecondsFrom: aStart until: anEnd [
	"Answer the seconds between aStart and anEnd, on any days, outside the inactive periods."

	^ (self slicesFrom: aStart to: anEnd) inject: 0 into: [ :sum :slice | sum + (self activeSecondsFrom: slice key to: slice value) ]
]

{ #category : 'printing' }
TokenConsumer >> adviceStringAt: aDateAndTime [
	"Answer what to do at aDateAndTime, in words: when the session share is known, the verdict on the pace of the week so far, then what to do today to follow the plan, in hours of work at full session speed (in percents without the session share)."

	^ String streamContents: [ :stream |
		  (self verdictStringAt: aDateAndTime) ifNotNil: [ :verdict |
			  stream
				  nextPutAll: verdict;
				  cr;
				  cr ].
		  self printTodayAt: aDateAndTime on: stream ]
]

{ #category : 'configuring' }
TokenConsumer >> alwaysActive [
	"Remove the daily inactive period: every hour until the weekly reset counts."

	inactiveLength := Duration zero
]

{ #category : 'private' }
TokenConsumer >> capacitiesOf: someSlices [
	"Answer, for each slice, the weekly percents its full sessions can burn, or nil when the session share is unknown. Until the session reset, the current session only gives what it has left."

	| sessionLeft |
	sessionShare ifNil: [ ^ someSlices collect: [ :each | nil ] ].
	sessionLeft := (sessionConsumed isNotNil and: [ sessionResetAt isNotNil ])
		               ifTrue: [ self sessionRemaining * sessionShare / 100 ]
		               ifFalse: [ 0 ].
	^ someSlices collect: [ :slice |
		  | split current |
		  split := slice key.
		  current := 0.
		  (sessionResetAt isNotNil and: [ sessionResetAt > slice key ]) ifTrue: [
			  split := sessionResetAt min: slice value.
			  current := (self sessionsFrom: slice key to: split) * sessionShare min: sessionLeft.
			  sessionLeft := sessionLeft - current ].
		  current + ((self sessionsFrom: split to: slice value) * sessionShare) ]
]

{ #category : 'computing' }
TokenConsumer >> capacityFrom: aDateAndTime [
	"Answer the weekly percents that full sessions can burn from aDateAndTime until the weekly reset."

	^ (self capacitiesOf: (self slicesFrom: aDateAndTime)) inject: 0 into: [ :sum :each | sum + each ]
]

{ #category : 'private' }
TokenConsumer >> cappedBurnOf: anIndex weights: someWeights capacities: someCapacities [
	"Answer the burn of a part left out of the split: its capacity when it was capped, 0 when it has no active time."

	^ (someWeights at: anIndex) > 0
		  ifTrue: [ someCapacities at: anIndex ]
		  ifFalse: [ 0 ]
]

{ #category : 'private' }
TokenConsumer >> dateOf: aDateAndTime [

	^ Date year: aDateAndTime year month: aDateAndTime month day: aDateAndTime dayOfMonth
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

{ #category : 'private' }
TokenConsumer >> lastMomentFrom: aDateAndTime satisfying: aBlock [
	"Answer the last moment, to the second, from aDateAndTime until the weekly reset for which aBlock holds, aBlock holding up to some moment and no longer after; aDateAndTime when it does not hold on the next whole second."

	| start low high |
	start := self class wholeSecondFrom: aDateAndTime.
	(aBlock value: start) ifFalse: [ ^ aDateAndTime ].
	low := 0.
	high := (weekResetAt - start) asSeconds + 1.
	[ high - low > 1 ] whileTrue: [
		| middle |
		middle := low + high // 2.
		(aBlock value: start + middle seconds)
			ifTrue: [ low := middle ]
			ifFalse: [ high := middle ] ].
	^ start + low seconds
]

{ #category : 'computing' }
TokenConsumer >> latestStartFrom: aDateAndTime [
	"Answer the last moment, from aDateAndTime on and to the second, from which burning full sessions during every active hour still uses the whole week before the reset. Answer nil when the session share is unknown or when it is already too late."

	sessionShare ifNil: [ ^ nil ].
	(self capacityFrom: aDateAndTime) < self weekRemaining ifTrue: [ ^ nil ].
	(self capacityFrom: weekResetAt) >= self weekRemaining ifTrue: [ ^ weekResetAt ].
	^ self lastMomentFrom: aDateAndTime satisfying: [ :moment | (self capacityFrom: moment) >= self weekRemaining ]
]

{ #category : 'computing' }
TokenConsumer >> paceAt: aDateAndTime [
	"Answer the weekly percents used per active hour since the start of the week (a week before the reset) until aDateAndTime, or nil when no active hour has passed."

	| elapsed |
	elapsed := self activeSecondsFrom: weekResetAt - 7 days until: aDateAndTime.
	elapsed > 0 ifFalse: [ ^ nil ].
	^ weekConsumed * 3600 / elapsed
]

{ #category : 'computing' }
TokenConsumer >> planFrom: aDateAndTime [
	"Answer, for each day from aDateAndTime until the weekly reset, the association of its date with the weekly percents to burn that day so that nothing is left at the reset. Each day gets a share proportional to its active hours (outside the inactive period) before the reset, but never more than its sessions can burn when the session share is known: the excess goes to the other days."

	| slices burns |
	slices := self slicesFrom: aDateAndTime.
	burns := self
		         spread: self weekRemaining
		         weights: (slices collect: [ :slice | self activeSecondsFrom: slice key to: slice value ])
		         capacities: (self capacitiesOf: slices).
	^ slices with: burns collect: [ :slice :burn | (self dateOf: slice key) -> burn ]
]

{ #category : 'printing' }
TokenConsumer >> planStringAt: aDateAndTime [
	"Answer the plan from aDateAndTime as text: the session state when known, the week state (with the latest start when the session share is known), then one line per day with the percents to burn and the weekly consumption to reach at its end."

	^ String streamContents: [ :stream |
		  stream nextPutAll: (self summaryStringAt: aDateAndTime).
		  self printPlanFrom: aDateAndTime on: stream ]
]

{ #category : 'private' }
TokenConsumer >> printBurn: aPercent more: aBoolean on: aStream [
	"Print the work that burns aPercent of the week to follow the plan, in hours when the session share is known; aBoolean tells whether it comes on top of what is already done that day."

	| more |
	more := aBoolean
		        ifTrue: [ ' more' ]
		        ifFalse: [ '' ].
	sessionShare ifNil: [
		aStream nextPutAll: 'you should burn '.
		self printPercent: aPercent on: aStream.
		^ aStream
			  nextPutAll: '% of the week';
			  nextPutAll: more;
			  nextPutAll: ' to follow the plan.' ].
	aStream
		nextPutAll: 'you should work ';
		nextPutAll: (self workStringFor: aPercent);
		nextPutAll: more;
		nextPutAll: ' to follow the plan.';
		cr;
		nextPutAll: 'This burns '.
	self printPercent: aPercent on: aStream.
	aStream nextPutAll: '% of the week, about '.
	self printSessions: (self sessionsToBurn: aPercent) on: aStream.
	aStream nextPut: $.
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

{ #category : 'private' }
TokenConsumer >> printLatestStartAt: aDateAndTime on: aStream [

	| lost |
	lost := self weekLostFrom: aDateAndTime.
	aStream cr.
	lost > 0 ifTrue: [
		aStream nextPutAll: 'Lost at the reset: '.
		self printPercent: lost on: aStream.
		^ aStream nextPutAll: '%, more than the sessions left can burn.' ].
	aStream nextPutAll: 'Latest start with full sessions: '.
	self printMomentOf: (self latestStartFrom: aDateAndTime) on: aStream.
	aStream nextPut: $.
]

{ #category : 'private' }
TokenConsumer >> printMomentOf: aDateAndTime on: aStream [

	self printDayOf: aDateAndTime on: aStream.
	aStream nextPutAll: ' at '.
	aDateAndTime asTime print24: true showSeconds: false on: aStream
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
TokenConsumer >> printPaceAt: aDateAndTime on: aStream [

	| pace |
	pace := (self paceAt: aDateAndTime) ifNil: [ ^ self ].
	aStream
		cr;
		nextPutAll: 'At your pace ('.
	self printPercent: pace on: aStream.
	aStream nextPutAll: '% per active hour), '.
	(self stuckAtPaceFrom: aDateAndTime)
		ifNil: [ aStream nextPutAll: 'the week is fully burnt before the reset.' ]
		ifNotNil: [ :moment |
			aStream nextPutAll: 'you can no longer burn everything from '.
			self printMomentOf: moment on: aStream.
			aStream nextPut: $. ]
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
TokenConsumer >> printSessions: aNumber on: aStream [
	"Print aNumber of sessions rounded to one decimal, with the words that fit: '0.4 of a session', '1 session', '1.3 sessions'."

	| rounded |
	rounded := (aNumber * 10) rounded / 10.
	self printPercent: rounded on: aStream.
	rounded < 1 ifTrue: [ ^ aStream nextPutAll: ' of a session' ].
	aStream nextPutAll: (rounded = 1
		 ifTrue: [ ' session' ]
		 ifFalse: [ ' sessions' ])
]

{ #category : 'private' }
TokenConsumer >> printTodayAt: aDateAndTime on: aStream [
	"Print what to do today, then on the next day when the week does not reset before."

	| slices plan |
	slices := self slicesFrom: aDateAndTime.
	slices ifEmpty: [ ^ self ].
	plan := self planFrom: aDateAndTime.
	aStream
		nextPutAll: 'Today (';
		nextPutAll: aDateAndTime dayOfWeekName;
		nextPutAll: '): '.
	self weekRemaining isZero ifTrue: [ ^ aStream nextPutAll: 'nothing more to do, the week is fully used.' ].
	(self activeSecondsFrom: slices first key to: slices first value) isZero
		ifTrue: [ aStream nextPutAll: 'nothing more to do, the rest of the day is inactive.' ]
		ifFalse: [ self printBurn: plan first value more: true on: aStream ].
	slices size > 1 ifFalse: [ ^ self ].
	aStream
		cr;
		nextPutAll: 'Tomorrow (';
		nextPutAll: slices second key dayOfWeekName;
		nextPutAll: '): '.
	self printBurn: plan second value more: false on: aStream
]

{ #category : 'private' }
TokenConsumer >> printTooLate: aPercent on: aStream [

	aStream nextPutAll: 'Too late: even if you work every remaining hour, '.
	self printPercent: aPercent on: aStream.
	aStream nextPutAll: '% of the week will be unused at the reset.'
]

{ #category : 'private' }
TokenConsumer >> printVerdictAtPace: aPace from: aDateAndTime on: aStream [

	| unused |
	unused := 100 - (self weekAtPace: aPace from: aDateAndTime to: weekResetAt).
	unused <= 0 ifTrue: [
		aStream nextPutAll: 'On track: if you keep your current pace, you will use the whole week before it resets on '.
		self printMomentOf: weekResetAt on: aStream.
		^ aStream nextPut: $. ].
	aStream nextPutAll: 'Behind: if you keep your current pace, '.
	self printPercent: unused on: aStream.
	aStream nextPutAll: '% of the week will be unused at the reset.'.
	(self stuckAtPaceFrom: aDateAndTime) ifNotNil: [ :stuck |
		aStream nextPutAll: ' Work more before '.
		self printMomentOf: stuck on: aStream.
		aStream nextPutAll: ': after that, even working every hour cannot use it all.' ]
]

{ #category : 'private' }
TokenConsumer >> printWeekOn: aStream [

	aStream nextPutAll: 'Week: '.
	self printPercent: self weekRemaining on: aStream.
	aStream nextPutAll: '% left, resets on '.
	self printMomentOf: weekResetAt on: aStream.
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

{ #category : 'private' }
TokenConsumer >> sessionLength [
	"Answer the length of a session window of the assistant."

	^ 5 hours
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

{ #category : 'accessing' }
TokenConsumer >> sessionShare [

	^ sessionShare
]

{ #category : 'accessing' }
TokenConsumer >> sessionShare: aPercent [
	"Set the weekly percents that one full session burns; nil when unknown, then the sessions do not limit the plan."

	sessionShare := aPercent
]

{ #category : 'private' }
TokenConsumer >> sessionsFrom: aStart to: anEnd [
	"Answer how many sessions fit in the active time between aStart and anEnd, both in the same day."

	^ (self activeSecondsFrom: aStart to: anEnd) / self sessionLength asSeconds
]

{ #category : 'computing' }
TokenConsumer >> sessionsToBurn: aPercent [
	"Answer how many full sessions burn aPercent of the week, or nil when the session share is unknown."

	^ sessionShare ifNotNil: [ aPercent / sessionShare ]
]

{ #category : 'private' }
TokenConsumer >> slicesFrom: aDateAndTime [
	"Answer the parts of the days from aDateAndTime until the weekly reset, as start -> end associations."

	^ self slicesFrom: aDateAndTime to: weekResetAt
]

{ #category : 'private' }
TokenConsumer >> slicesFrom: aStart to: anEnd [
	"Answer the parts of the days between aStart and anEnd, as start -> end associations."

	| slices start |
	slices := OrderedCollection new.
	start := aStart.
	[ start < anEnd ] whileTrue: [
		| end |
		end := (self class midnightAfter: start) min: anEnd.
		slices add: start -> end.
		start := end ].
	^ slices
]

{ #category : 'private' }
TokenConsumer >> spread: aTotal weights: someWeights capacities: someCapacities [
	"Answer aTotal split in proportion to someWeights, none above its capacity (nil: no limit). What a capped part cannot take is split between the others; what none can take is left out."

	| open left totalWeight capped |
	open := (1 to: someWeights size) select: [ :index | (someWeights at: index) > 0 ].
	left := aTotal.
	[
		totalWeight := open inject: 0 into: [ :sum :index | sum + (someWeights at: index) ].
		capped := open select: [ :index |
			          (someCapacities at: index) isNotNil and: [
				          left * (someWeights at: index) / totalWeight >= (someCapacities at: index) ] ].
		capped isNotEmpty ] whileTrue: [
			left := left - (capped inject: 0 into: [ :sum :index | sum + (someCapacities at: index) ]).
			open := open copyWithoutAll: capped ].
	^ (1 to: someWeights size) collect: [ :index |
		  (open includes: index)
			  ifTrue: [ left * (someWeights at: index) / totalWeight ]
			  ifFalse: [ self cappedBurnOf: index weights: someWeights capacities: someCapacities ] ]
]

{ #category : 'computing' }
TokenConsumer >> stuckAtPaceFrom: aDateAndTime [
	"Answer the last moment, to the second, from which, after going on at the pace of the week so far, full sessions during every active hour still burn the whole week before the reset. Answer nil when the session share or the pace is unknown, or when the pace burns the whole week anyway."

	| pace burnsEverything |
	sessionShare ifNil: [ ^ nil ].
	pace := (self paceAt: aDateAndTime) ifNil: [ ^ nil ].
	burnsEverything := [ :moment | (self weekAtPace: pace from: aDateAndTime to: moment) + (self capacityFrom: moment) >= 100 ].
	(burnsEverything value: weekResetAt) ifTrue: [ ^ nil ].
	^ self lastMomentFrom: aDateAndTime satisfying: burnsEverything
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

{ #category : 'printing' }
TokenConsumer >> summaryStringAt: aDateAndTime [
	"Answer the state of the session and of the week, then, when the session share is known, the last moment to start burning full sessions (or what will be lost when it is too late) and when the pace of the week so far gets stuck."

	sessionShare ifNil: [ ^ self summaryString ].
	^ String streamContents: [ :stream |
		  stream nextPutAll: self summaryString.
		  self printLatestStartAt: aDateAndTime on: stream.
		  self printPaceAt: aDateAndTime on: stream ]
]

{ #category : 'printing' }
TokenConsumer >> verdictStringAt: aDateAndTime [
	"Answer whether the whole week can still be used at aDateAndTime: too late even with full sessions, behind at the pace so far (and, with the session share, until when to work more), or on track. Answer nil when the pace is unknown and it is not too late."

	| lost pace |
	lost := sessionShare ifNil: [ 0 ] ifNotNil: [ self weekLostFrom: aDateAndTime ].
	pace := self paceAt: aDateAndTime.
	(lost <= 0 and: [ pace isNil ]) ifTrue: [ ^ nil ].
	^ String streamContents: [ :stream |
		  lost > 0
			  ifTrue: [ self printTooLate: lost on: stream ]
			  ifFalse: [ self printVerdictAtPace: pace from: aDateAndTime on: stream ] ]
]

{ #category : 'accessing' }
TokenConsumer >> week: aPercent [

	weekConsumed := aPercent
]

{ #category : 'private' }
TokenConsumer >> weekAtPace: aPace from: aStart to: anEnd [
	"Answer the weekly percents used at anEnd when going on from aStart at aPace, percents per active hour."

	^ weekConsumed + (aPace * (self activeSecondsFrom: aStart until: anEnd) / 3600) min: 100
]

{ #category : 'computing' }
TokenConsumer >> weekAtPaceFrom: aDateAndTime [
	"Answer, for each day from aDateAndTime until the weekly reset, the association of its date with the weekly percents used by its end when going on at the pace of the week so far; nil when the pace is unknown."

	| pace |
	pace := self paceAt: aDateAndTime.
	^ (self slicesFrom: aDateAndTime) collect: [ :slice |
		  (self dateOf: slice key) -> (pace ifNotNil: [ self weekAtPace: pace from: aDateAndTime to: slice value ]) ]
]

{ #category : 'accessing' }
TokenConsumer >> weekConsumed [

	^ weekConsumed
]

{ #category : 'computing' }
TokenConsumer >> weekLostFrom: aDateAndTime [
	"Answer the weekly percents that the plan from aDateAndTime cannot burn before the reset: the sessions left are too few."

	^ self weekRemaining - ((self planFrom: aDateAndTime) inject: 0 into: [ :sum :each | sum + each value ])
]

{ #category : 'computing' }
TokenConsumer >> weekMinimumsFrom: aDateAndTime [
	"Answer, for each day from aDateAndTime until the weekly reset, the association of its date with the weekly percents to reach at least by its end: below it, the following days cannot burn what is left. The minimum is nil when the session share is unknown."

	^ (self slicesFrom: aDateAndTime) collect: [ :slice |
		  (self dateOf: slice key) -> (sessionShare ifNotNil: [ 100 - (self capacityFrom: slice value) max: weekConsumed ]) ]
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

{ #category : 'printing' }
TokenConsumer >> workStringFor: aPercent [
	"Answer the time of work, at full session speed, that burns aPercent of the week, such as '6h24'; nil when the session share is unknown."

	| minutes |
	sessionShare ifNil: [ ^ nil ].
	minutes := (aPercent * self sessionLength asSeconds / sessionShare / 60) rounded.
	^ String streamContents: [ :stream |
		  stream
			  print: minutes // 60;
			  nextPut: $h.
		  minutes \\ 60 < 10 ifTrue: [ stream nextPut: $0 ].
		  stream print: minutes \\ 60 ]
]
