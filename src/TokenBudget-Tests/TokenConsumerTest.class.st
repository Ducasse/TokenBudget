"
I check `TokenConsumer` on a fixed moment (Tuesday 2026-12-01 10:00) with 40 percents of the session and 50 percents of the week used, and a weekly reset on Thursday 2026-12-03 at 12:00: the 50 percents left spread over 50 hours, 1 percent per hour.
"
Class {
	#name : 'TokenConsumerTest',
	#superclass : 'TestCase',
	#category : 'TokenBudget-Tests',
	#package : 'TokenBudget-Tests'
}

{ #category : 'running' }
TokenConsumerTest >> consumer [
	"Active around the clock, so that each hour weighs the same."

	^ self dayOnlyConsumer
		  alwaysActive;
		  yourself
]

{ #category : 'running' }
TokenConsumerTest >> dayOnlyConsumer [

	^ TokenConsumer
		  session: 40
		  week: 50
		  sessionResetAt: (DateAndTime fromString: '2026-12-01T13:30:00+00:00')
		  weekResetAt: (DateAndTime fromString: '2026-12-03T12:00:00+00:00')
]

{ #category : 'running' }
TokenConsumerTest >> now [

	^ DateAndTime fromString: '2026-12-01T10:00:00+00:00'
]

{ #category : 'running' }
TokenConsumerTest >> sharesOf: aConsumer from: aString [

	^ (aConsumer planFrom: (DateAndTime fromString: aString)) collect: [ :each | each value ] as: Array
]

{ #category : 'tests - inactive period' }
TokenConsumerTest >> testCustomInactivePeriod [
	"Inactive from 20:00 to 8:00: 10 + 12 + 4 active hours."

	| consumer |
	consumer := self dayOnlyConsumer.
	consumer
		week: 74;
		inactiveFrom: '20:00' for: 12 hours.
	self assert: (self sharesOf: consumer from: '2026-12-01T10:00:00+00:00') equals: #( 10 12 4 )
]

{ #category : 'tests - inactive period' }
TokenConsumerTest >> testDayOnlyPlanSkipsTheNight [
	"30 percents left over 30 active hours (10:00-22:00 on Tuesday, 8:00-22:00 on Wednesday, 8:00-12:00 on Thursday): 1 percent per hour."

	self
		assert: (self
			 sharesOf: (self dayOnlyConsumer
				  week: 70;
				  yourself)
			 from: '2026-12-01T10:00:00+00:00')
		equals: #( 12 14 4 )
]

{ #category : 'tests - inactive period' }
TokenConsumerTest >> testDayOnlyPlanStartingDuringTheNightGivesNothingToThatDay [

	self
		assert: (self
			 sharesOf: (self dayOnlyConsumer
				  week: 82;
				  yourself)
			 from: '2026-12-01T23:00:00+00:00')
		equals: #( 0 14 4 )
]

{ #category : 'tests - inactive period' }
TokenConsumerTest >> testDefaultInactivePeriodIsTheNight [

	| consumer |
	consumer := TokenConsumer new.
	self assert: consumer inactiveStart equals: (Time hour: 22 minute: 0 second: 0).
	self assert: consumer inactiveLength equals: 10 hours
]

{ #category : 'tests' }
TokenConsumerTest >> testPlanAfterTheWeeklyResetIsEmpty [

	self assertEmpty: (self consumer planFrom: (DateAndTime fromString: '2026-12-04T00:00:00+00:00'))
]

{ #category : 'tests' }
TokenConsumerTest >> testPlanCoversEveryDayUntilTheWeeklyReset [

	self
		assert: ((self consumer planFrom: self now) collect: [ :each | each key ] as: Array)
		equals: ((1 to: 3) collect: [ :day | Date year: 2026 month: 12 day: day ] as: Array)
]

{ #category : 'tests' }
TokenConsumerTest >> testPlanSharesFollowTheHoursOfEachDay [
	"50 percents left over 50 hours (14 on Tuesday, 24 on Wednesday, 12 on Thursday until the reset): 1 percent per hour."

	self assert: ((self consumer planFrom: self now) collect: [ :each | each value ] as: Array) equals: #( 14 24 12 )
]

{ #category : 'tests' }
TokenConsumerTest >> testPlanStringAtGivesOneLinePerDay [

	self
		assert: ((self consumer planStringAt: self now) lines allButFirst: 2)
		equals: #( 'Tuesday 2026-12-01: burn 14.0% (week at 64.0%)' 'Wednesday 2026-12-02: burn 24.0% (week at 88.0%)'
			   'Thursday 2026-12-03: burn 12.0% (week at 100.0%)' )
]

{ #category : 'tests' }
TokenConsumerTest >> testPlanStringAtStartsWithTheSession [

	self assert: (self consumer planStringAt: self now) lines first equals: 'Session: 60% left, resets at 13:30.'
]

{ #category : 'tests' }
TokenConsumerTest >> testPlanStringAtWithoutSessionStartsWithTheWeek [

	| consumer |
	consumer := self consumer.
	consumer
		session: nil;
		sessionResetAt: nil.
	self assert: (consumer planStringAt: self now) lines first equals: 'Week: 50% left, resets on Thursday 2026-12-03 at 12:00.'
]

{ #category : 'tests' }
TokenConsumerTest >> testPlanWhenWeekFullyConsumedGivesZeroEveryDay [

	self
		assert: ((self consumer
			  week: 100;
			  planFrom: self now) collect: [ :each | each value ] as: Array)
		equals: #( 0 0 0 )
]

{ #category : 'tests - inactive period' }
TokenConsumerTest >> testPlanWithoutActiveTimeGivesZeroEveryDay [

	| consumer |
	consumer := self dayOnlyConsumer.
	consumer weekResetAt: (DateAndTime fromString: '2026-12-02T07:00:00+00:00').
	self assert: (self sharesOf: consumer from: '2026-12-01T23:00:00+00:00') equals: #( 0 0 )
]

{ #category : 'tests' }
TokenConsumerTest >> testSessionRemaining [

	self assert: self consumer sessionRemaining equals: 60
]

{ #category : 'tests' }
TokenConsumerTest >> testSummaryPrintsAFractionalPercentWithOneDecimal [

	self
		assert: (self consumer
			 week: 58.83;
			 summaryString) lines last
		equals: 'Week: 41.2% left, resets on Thursday 2026-12-03 at 12:00.'
]

{ #category : 'tests' }
TokenConsumerTest >> testSummaryPrintsAWholeFloatPercentWithoutDecimals [

	self
		assert: (self consumer
			 week: 50.0;
			 summaryString) lines last
		equals: 'Week: 50% left, resets on Thursday 2026-12-03 at 12:00.'
]

{ #category : 'tests' }
TokenConsumerTest >> testWeekRemaining [

	self assert: self consumer weekRemaining equals: 50
]

{ #category : 'tests' }
TokenConsumerTest >> testWeekRemainingWhenOverConsumedIsZero [

	self
		assert: (self consumer
			 week: 120;
			 weekRemaining)
		equals: 0
]

{ #category : 'tests' }
TokenConsumerTest >> testWeekResetsEveryAtAfter [

	| consumer |
	consumer := self consumer.
	consumer weekResetsEvery: #Monday at: '21:00' after: self now.
	self assert: consumer weekResetAt equals: (DateAndTime fromString: '2026-12-07T21:00:00+00:00')
]
