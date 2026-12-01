"
I plan the use of a weekly token budget (such as the weekly limit of an AI assistant) so that nothing is wasted when it resets.
I know the `budget`, how much is already `consumed`, when the budget is reset (`resetAt`) and the `burnRate`: the tokens used by one hour of work.
From them I compute the remaining tokens, the working time they need (`hoursNeeded`) and the latest moment to start working (`latestStart`). `adviceAt:` sums it up as a sentence.

## Examples

```
TokenBudgetPlanner exampleAdviceNow
```

## Design Rationale

- The unit of the budget is free: tokens or percents, as long as `budget`, `consumed` and `burnRate` use the same one.
- The queries take the current moment as an argument (`slackAt:`, `isTooLateAt:`, `requiredRateAt:`, `adviceAt:`, `lostAt:`) instead of reading the clock, so the answers are reproducible.
- `latestStart` assumes nonstop work at `burnRate` until the reset: it is the deadline, not a comfortable plan. `requiredRateAt:` gives the even pace from now on instead.

## Usage

The user creates me with `budget:consumed:resetAt:burnRate:`, or with `budget:consumed:burnRate:` followed by `resetsEvery: #Sunday at: '23:00'` for a budget that resets every week, and asks me `adviceAt: DateAndTime now`. I am mutable: update `consumed:` as the week goes and ask again.

## Invariants and Assumptions

- `burnRate` must be positive, otherwise `hoursNeeded` signals an error.
- When `consumed` exceeds `budget`, `remaining` answers 0.
"
Class {
	#name : 'TokenBudgetPlanner',
	#superclass : 'Object',
	#instVars : [
		'budget',
		'consumed',
		'resetAt',
		'burnRate'
	],
	#category : 'TokenBudget',
	#package : 'TokenBudget'
}

{ #category : 'instance creation' }
TokenBudgetPlanner class >> budget: aBudget consumed: aConsumption burnRate: aRate [
	"Answer a planner without reset moment; set it with resetAt: or resetsEvery:at:."

	^ self new
		  budget: aBudget;
		  consumed: aConsumption;
		  burnRate: aRate;
		  yourself
]

{ #category : 'instance creation' }
TokenBudgetPlanner class >> budget: aBudget consumed: aConsumption resetAt: aDateAndTime burnRate: aRate [

	^ self new
		  budget: aBudget;
		  consumed: aConsumption;
		  resetAt: aDateAndTime;
		  burnRate: aRate;
		  yourself
]

{ #category : 'examples' }
TokenBudgetPlanner class >> exampleAdviceNow [
	"Shows, in an inspector, when to start working to use the remaining half of the weekly budget."

	<example>
	^ (self instanceHalfConsumed adviceAt: DateAndTime now) inspect
]

{ #category : 'instances' }
TokenBudgetPlanner class >> instanceHalfConsumed [
	"Half of a weekly budget expressed in percent is used, the budget resets every Sunday at 23:00, and one hour of work consumes 5 percent."

	<sampleInstance>
	^ (self budget: 100 consumed: 50 burnRate: 5)
		  resetsEvery: #Sunday at: '23:00';
		  yourself
]

{ #category : 'computing' }
TokenBudgetPlanner class >> nextReset: aDayName at: aTime after: aDateAndTime [
	"Answer the first moment strictly after aDateAndTime that falls on aDayName at aTime, in the offset of aDateAndTime."

	| date candidate |
	date := aDateAndTime asDate.
	[
		candidate := DateAndTime
			             year: date year
			             month: date monthIndex
			             day: date dayOfMonth
			             hour: aTime hour
			             minute: aTime minute
			             second: aTime second
			             offset: aDateAndTime offset.
		candidate dayOfWeekName = aDayName and: [ candidate > aDateAndTime ] ] whileFalse: [ date := date addDays: 1 ].
	^ candidate
]

{ #category : 'printing' }
TokenBudgetPlanner >> adviceAt: aDateAndTime [
	"Answer a sentence telling, at aDateAndTime, when to start using the tokens left."

	self remaining isZero ifTrue: [ ^ 'Budget fully consumed.' ].
	^ String streamContents: [ :stream |
		  stream
			  print: self remaining;
			  nextPutAll: ' tokens left, i.e. ';
			  nextPutAll: (self minutesOf: self hoursNeeded);
			  nextPutAll: ' of work. '.
		  (self isTooLateAt: aDateAndTime)
			  ifTrue: [
				  stream
					  nextPutAll: 'Too late: even working nonstop, ';
					  print: (self lostAt: aDateAndTime) rounded;
					  nextPutAll: ' tokens will be lost.' ]
			  ifFalse: [
				  stream nextPutAll: 'Start at the latest on '.
				  self latestStart printYMDOn: stream.
				  stream space.
				  self latestStart asTime print24: true showSeconds: false on: stream.
				  stream
					  nextPutAll: ' (in ';
					  nextPutAll: (self minutesOf: (self slackAt: aDateAndTime));
					  nextPutAll: ').' ] ]
]

{ #category : 'accessing' }
TokenBudgetPlanner >> budget [

	^ budget
]

{ #category : 'accessing' }
TokenBudgetPlanner >> budget: aNumber [

	budget := aNumber
]

{ #category : 'accessing' }
TokenBudgetPlanner >> burnRate [

	^ burnRate
]

{ #category : 'accessing' }
TokenBudgetPlanner >> burnRate: aNumber [

	burnRate := aNumber
]

{ #category : 'accessing' }
TokenBudgetPlanner >> consumed [

	^ consumed
]

{ #category : 'accessing' }
TokenBudgetPlanner >> consumed: aNumber [

	consumed := aNumber
]

{ #category : 'computing' }
TokenBudgetPlanner >> hoursNeeded [
	"Answer the working time needed to use the remaining tokens at my burn rate."

	burnRate > 0 ifFalse: [ ^ self error: 'The burn rate must be positive' ].
	^ Duration seconds: (self remaining * 3600 / burnRate) rounded
]

{ #category : 'testing' }
TokenBudgetPlanner >> isTooLateAt: aDateAndTime [

	^ (self slackAt: aDateAndTime) negative
]

{ #category : 'computing' }
TokenBudgetPlanner >> latestStart [
	"Answer the last moment to start working continuously so that the remaining tokens are used before the reset."

	^ resetAt - self hoursNeeded
]

{ #category : 'computing' }
TokenBudgetPlanner >> lostAt: aDateAndTime [
	"Answer the tokens that cannot be used anymore when starting at aDateAndTime and working nonstop until the reset."

	^ self remaining - (burnRate * (resetAt - aDateAndTime) asSeconds / 3600) max: 0
]

{ #category : 'private' }
TokenBudgetPlanner >> minutesOf: aDuration [

	^ (Duration minutes: (aDuration asSeconds / 60) floor) humanReadablePrintString
]

{ #category : 'printing' }
TokenBudgetPlanner >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		print: consumed;
		nextPut: $/;
		print: budget;
		nextPutAll: ' reset ';
		print: resetAt;
		nextPut: $)
]

{ #category : 'computing' }
TokenBudgetPlanner >> remaining [
	"Answer the amount of tokens still to use before the reset."

	^ budget - consumed max: 0
]

{ #category : 'computing' }
TokenBudgetPlanner >> requiredRateAt: aDateAndTime [
	"Answer the tokens per hour to use from aDateAndTime on, spread evenly until the reset."

	| hoursLeft |
	hoursLeft := (resetAt - aDateAndTime) asSeconds / 3600.
	hoursLeft > 0 ifFalse: [ ^ 0 ].
	^ self remaining / hoursLeft
]

{ #category : 'accessing' }
TokenBudgetPlanner >> resetAt [

	^ resetAt
]

{ #category : 'accessing' }
TokenBudgetPlanner >> resetAt: aDateAndTime [

	resetAt := aDateAndTime
]

{ #category : 'accessing' }
TokenBudgetPlanner >> resetsEvery: aDayName at: aTimeString [
	"Set the reset moment to the next aDayName (e.g. #Sunday) at aTimeString (e.g. '23:00'), local time, for a budget that resets every week."

	resetAt := self class nextReset: aDayName at: (Time fromString: aTimeString) after: DateAndTime now
]

{ #category : 'computing' }
TokenBudgetPlanner >> slackAt: aDateAndTime [
	"Answer how long I can still wait at aDateAndTime before starting; negative when it is too late."

	^ self latestStart - aDateAndTime
]
