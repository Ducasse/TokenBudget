"
I check the computations of `TokenBudgetPlanner` on a fixed reset date (2026-12-07 9:00), a budget of 100, 40 consumed and a burn rate of 10 per hour, so that the remaining 60 tokens need 6 hours of work and must be started at 3:00.
"
Class {
	#name : 'TokenBudgetPlannerTest',
	#superclass : 'TestCase',
	#category : 'TokenBudget-Tests',
	#package : 'TokenBudget-Tests'
}

{ #category : 'helpers' }
TokenBudgetPlannerTest >> planner [
	"100 tokens per week, 40 already used, 10 tokens burnt per hour of work."

	^ TokenBudgetPlanner
		  budget: 100
		  consumed: 40
		  resetAt: self resetDate
		  burnRate: 10
]

{ #category : 'helpers' }
TokenBudgetPlannerTest >> resetDate [

	^ DateAndTime
		  year: 2026
		  month: 12
		  day: 7
		  hour: 9
		  minute: 0
		  second: 0
]

{ #category : 'tests' }
TokenBudgetPlannerTest >> testAdviceWhenLate [

	self assert: ((self planner adviceAt: self resetDate - (Duration hours: 2)) includesSubstring: 'Too late')
]

{ #category : 'tests' }
TokenBudgetPlannerTest >> testAdviceWhenNothingLeft [

	self assert: ((self planner
		  consumed: 100;
		  adviceAt: self resetDate - (Duration hours: 2)) includesSubstring: 'consumed')
]

{ #category : 'tests' }
TokenBudgetPlannerTest >> testAdviceWhenOnTime [

	self
		assert: (self planner adviceAt: self resetDate - (Duration hours: 10))
		equals: '60 tokens left, i.e. 6 hours of work. Start at the latest on 2026-12-07 03:00 (in 4 hours).'
]

{ #category : 'tests' }
TokenBudgetPlannerTest >> testHoursNeeded [

	self assert: self planner hoursNeeded equals: (Duration hours: 6)
]

{ #category : 'tests' }
TokenBudgetPlannerTest >> testHoursNeededWithFractionalResult [

	self
		assert: (self planner
			 burnRate: 40;
			 hoursNeeded)
		equals: (Duration minutes: 90)
]

{ #category : 'tests - errors' }
TokenBudgetPlannerTest >> testHoursNeededWithZeroBurnRateRaisesError [

	self
		should: [
			self planner
				burnRate: 0;
				hoursNeeded ]
		raise: Error
]

{ #category : 'tests' }
TokenBudgetPlannerTest >> testIsNotTooLateBeforeLatestStart [

	self deny: (self planner isTooLateAt: self resetDate - (Duration hours: 10))
]

{ #category : 'tests' }
TokenBudgetPlannerTest >> testIsTooLateAfterLatestStart [

	self assert: (self planner isTooLateAt: self resetDate - (Duration hours: 2))
]

{ #category : 'tests' }
TokenBudgetPlannerTest >> testLatestStart [

	self assert: self planner latestStart equals: (DateAndTime
		 year: 2026
		 month: 12
		 day: 7
		 hour: 3
		 minute: 0
		 second: 0)
]

{ #category : 'tests' }
TokenBudgetPlannerTest >> testLostWhenLate [
	"2 hours left at 10 tokens per hour: 20 of the 60 tokens can still be used."

	self assert: (self planner lostAt: self resetDate - (Duration hours: 2)) equals: 40
]

{ #category : 'tests - weekly reset' }
TokenBudgetPlannerTest >> testNextResetAtResetTimeIsTheFollowingWeek [

	self
		assert: (TokenBudgetPlanner nextReset: #Sunday at: (Time fromString: '23:00') after: (DateAndTime
			  year: 2026
			  month: 12
			  day: 6
			  hour: 23
			  minute: 0
			  second: 0))
		equals: (DateAndTime
			 year: 2026
			 month: 12
			 day: 13
			 hour: 23
			 minute: 0
			 second: 0)
]

{ #category : 'tests - weekly reset' }
TokenBudgetPlannerTest >> testNextResetLaterInTheWeek [
	"From Monday 30 November 2026, the next Sunday 23:00 is 6 December."

	self
		assert: (TokenBudgetPlanner nextReset: #Sunday at: (Time fromString: '23:00') after: (DateAndTime
			  year: 2026
			  month: 11
			  day: 30
			  hour: 10
			  minute: 0
			  second: 0))
		equals: (DateAndTime
			 year: 2026
			 month: 12
			 day: 6
			 hour: 23
			 minute: 0
			 second: 0)
]

{ #category : 'tests - weekly reset' }
TokenBudgetPlannerTest >> testNextResetSameDayAfterResetTime [

	self
		assert: (TokenBudgetPlanner nextReset: #Sunday at: (Time fromString: '23:00') after: (DateAndTime
			  year: 2026
			  month: 12
			  day: 6
			  hour: 23
			  minute: 30
			  second: 0))
		equals: (DateAndTime
			 year: 2026
			 month: 12
			 day: 13
			 hour: 23
			 minute: 0
			 second: 0)
]

{ #category : 'tests - weekly reset' }
TokenBudgetPlannerTest >> testNextResetSameDayBeforeResetTime [

	self
		assert: (TokenBudgetPlanner nextReset: #Sunday at: (Time fromString: '23:00') after: (DateAndTime
			  year: 2026
			  month: 12
			  day: 6
			  hour: 20
			  minute: 0
			  second: 0))
		equals: (DateAndTime
			 year: 2026
			 month: 12
			 day: 6
			 hour: 23
			 minute: 0
			 second: 0)
]

{ #category : 'tests' }
TokenBudgetPlannerTest >> testNothingLostWhenOnTime [

	self assert: (self planner lostAt: self resetDate - (Duration hours: 10)) equals: 0
]

{ #category : 'tests' }
TokenBudgetPlannerTest >> testRemaining [

	self assert: self planner remaining equals: 60
]

{ #category : 'tests' }
TokenBudgetPlannerTest >> testRemainingNeverNegative [

	self
		assert: (self planner
			 consumed: 120;
			 remaining)
		equals: 0
]

{ #category : 'tests' }
TokenBudgetPlannerTest >> testRequiredRate [
	"60 tokens left and 12 hours before the reset: 5 tokens per hour."

	self assert: (self planner requiredRateAt: self resetDate - (Duration hours: 12)) equals: 5
]

{ #category : 'tests' }
TokenBudgetPlannerTest >> testSlackBeforeLatestStart [

	self assert: (self planner slackAt: self resetDate - (Duration hours: 10)) equals: (Duration hours: 4)
]

{ #category : 'tests' }
TokenBudgetPlannerTest >> testSlackIsNegativeWhenLate [

	self assert: (self planner slackAt: self resetDate - (Duration hours: 2)) equals: (Duration hours: -4)
]

{ #category : 'tests - weekly reset' }
TokenBudgetPlannerTest >> testWeeklyResetCreation [

	| planner |
	planner := (TokenBudgetPlanner budget: 100 consumed: 40 burnRate: 10)
		           resetsEvery: #Sunday at: '23:00';
		           yourself.
	self assert: planner resetAt dayOfWeekName equals: #Sunday.
	self assert: planner resetAt asTime equals: (Time fromString: '23:00').
	self assert: planner resetAt > DateAndTime now.
	self assert: planner resetAt - DateAndTime now <= (Duration days: 7)
]
