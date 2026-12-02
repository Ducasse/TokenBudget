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

{ #category : 'tests - pace' }
TokenConsumerTest >> pacedConsumer [
	"The week started on Thursday 2026-11-26 at 12:00: by Tuesday 10:00, 68 active hours passed and 68 percents were used, 1 per hour. A full session burns 10 percents of the week, 2 per hour."

	^ self dayOnlyConsumer
		  week: 68;
		  sessionShare: 10;
		  yourself
]

{ #category : 'tests - session limit' }
TokenConsumerTest >> sessionLimitedConsumer [
	"One full session burns 5 weekly percents. Tuesday can burn 3 (60 percent of the current session, until 13:30) + 8.5 (8.5 hours after it) = 11.5, Wednesday 14 hours / 5 * 5 = 14 and Thursday 4."

	^ self dayOnlyConsumer
		  sessionShare: 5;
		  yourself
]

{ #category : 'running' }
TokenConsumerTest >> sharesOf: aConsumer from: aString [

	^ (aConsumer planFrom: (DateAndTime fromString: aString)) collect: [ :each | each value ] as: Array
]

{ #category : 'tests - advice' }
TokenConsumerTest >> testAdviceAtTheStartOfTheWeekHasNoVerdict [

	self assert:
		((self pacedConsumer adviceStringAt: (DateAndTime fromString: '2026-11-26T12:00:00+00:00')) beginsWith: 'Today (Thursday): ')
]

{ #category : 'tests - advice' }
TokenConsumerTest >> testAdviceDuringTheNightGivesTomorrow [

	self
		assert: ((self pacedConsumer adviceStringAt: (DateAndTime fromString: '2026-12-01T23:00:00+00:00')) lines last: 3)
		equals: #( 'Today (Tuesday): nothing more to do, the rest of the day is inactive.'
			   'Tomorrow (Wednesday): you should work 12h27 to follow the plan.'
			   'This burns 24.9% of the week, about 2.5 sessions.' )
]

{ #category : 'tests - advice' }
TokenConsumerTest >> testAdviceGivesLessThanASession [

	self
		assert: (self pacedConsumer
			 week: 90;
			 adviceStringAt: self now) lines fourth
		equals: 'This burns 4% of the week, about 0.4 of a session.'
]

{ #category : 'tests - advice' }
TokenConsumerTest >> testAdviceGivesTheWorkOfTodayAndTomorrow [
	"Today gets 32 * 12 / 30 = 12.8 percents and Wednesday 32 * 14 / 30 = 14.9; a full session burns 10 in 5 hours, 2 per hour: 6.4 and 7.47 hours."

	self
		assert: ((self pacedConsumer adviceStringAt: self now) lines allButFirst: 2)
		equals: #( 'Today (Tuesday): you should work 6h24 more to follow the plan.'
			   'This burns 12.8% of the week, about 1.3 sessions.' 'Tomorrow (Wednesday): you should work 7h28 to follow the plan.'
			   'This burns 14.9% of the week, about 1.5 sessions.' )
]

{ #category : 'tests - advice' }
TokenConsumerTest >> testAdviceOnTheLastDayHasNoTomorrow [

	self deny:
		((self pacedConsumer adviceStringAt: (DateAndTime fromString: '2026-12-03T09:00:00+00:00')) lines anySatisfy: [ :line |
			 line beginsWith: 'Tomorrow' ])
]

{ #category : 'tests - advice' }
TokenConsumerTest >> testAdviceWhenBehindTellsWhatIsUnusedAndUntilWhen [

	self
		assert: (self pacedConsumer adviceStringAt: self now) lines first
		equals:
		'Behind: if you keep your current pace, 2% of the week will be unused at the reset. Work more before Thursday 2026-12-03 at 10:00: after that, even working every hour cannot use it all.'
]

{ #category : 'tests - advice' }
TokenConsumerTest >> testAdviceWhenOnTrackTellsTheReset [

	self
		assert: (self pacedConsumer
			 week: 85;
			 adviceStringAt: self now) lines first
		equals: 'On track: if you keep your current pace, you will use the whole week before it resets on Thursday 2026-12-03 at 12:00.'
]

{ #category : 'tests - advice' }
TokenConsumerTest >> testAdviceWhenTooLateTellsWhatIsLost [

	self
		assert: (self sessionLimitedConsumer
			 week: 70;
			 adviceStringAt: self now) lines first
		equals: 'Too late: even if you work every remaining hour, 0.5% of the week will be unused at the reset.'
]

{ #category : 'tests - advice' }
TokenConsumerTest >> testAdviceWithoutSessionShareGivesTodayInPercents [

	self
		assert: ((self dayOnlyConsumer
			  week: 70;
			  adviceStringAt: self now) lines allButFirst: 2)
		equals: #( 'Today (Tuesday): you should burn 12% of the week more to follow the plan.'
			   'Tomorrow (Wednesday): you should burn 14% of the week to follow the plan.' )
]

{ #category : 'tests - advice' }
TokenConsumerTest >> testAdviceWithoutSessionShareWhenBehindTellsWhatIsUnused [
	"34 percents in 68 active hours: 0.5 per hour, so 49 at the reset."

	self
		assert: (self dayOnlyConsumer
			 week: 34;
			 adviceStringAt: self now) lines first
		equals: 'Behind: if you keep your current pace, 51% of the week will be unused at the reset.'
]

{ #category : 'tests - advice' }
TokenConsumerTest >> testAdviceWithoutSessionShareWhenOnTrack [

	self
		assert: (self dayOnlyConsumer
			 week: 70;
			 adviceStringAt: self now) lines first
		equals: 'On track: if you keep your current pace, you will use the whole week before it resets on Thursday 2026-12-03 at 12:00.'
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

{ #category : 'tests - session limit' }
TokenConsumerTest >> testLargeSessionShareKeepsTheHourlySplit [

	| consumer |
	consumer := self dayOnlyConsumer.
	consumer
		week: 70;
		sessionShare: 100.
	self assert: (self sharesOf: consumer from: '2026-12-01T10:00:00+00:00') equals: #( 12 14 4 )
]

{ #category : 'tests - session limit' }
TokenConsumerTest >> testLatestStartFromAFractionalMomentIsOnAWholeSecond [

	self
		assert: (self sessionLimitedConsumer
			 week: 80;
			 latestStartFrom: self now + 500 milliSeconds)
		equals: (DateAndTime fromString: '2026-12-01T20:00:00+00:00')
]

{ #category : 'tests - session limit' }
TokenConsumerTest >> testLatestStartIsTheLastMomentFullSessionsBurnEverything [
	"20 percents left: from Tuesday 20:00, the sessions still burn 2 that evening, 14 on Wednesday and 4 on Thursday."

	self
		assert: (self sessionLimitedConsumer
			 week: 80;
			 latestStartFrom: self now)
		equals: (DateAndTime fromString: '2026-12-01T20:00:00+00:00')
]

{ #category : 'tests - session limit' }
TokenConsumerTest >> testLatestStartWhenTooLateIsNil [

	self assert: (self sessionLimitedConsumer
		 week: 70;
		 latestStartFrom: self now) isNil
]

{ #category : 'tests - session limit' }
TokenConsumerTest >> testLatestStartWithoutSessionShareIsNil [

	self assert: (self dayOnlyConsumer latestStartFrom: self now) isNil
]

{ #category : 'tests - session limit' }
TokenConsumerTest >> testNothingLostWithoutSessionShare [

	self assert: (self dayOnlyConsumer weekLostFrom: self now) equals: 0
]

{ #category : 'tests - pace' }
TokenConsumerTest >> testPaceIsTheWeekUsedPerActiveHourSinceTheWeekStart [

	self assert: (self pacedConsumer paceAt: self now) equals: 1
]

{ #category : 'tests - pace' }
TokenConsumerTest >> testPaceWithoutActiveTimeIsNil [

	self assert: (self pacedConsumer paceAt: (DateAndTime fromString: '2026-11-26T12:00:00+00:00')) isNil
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

{ #category : 'tests - session limit' }
TokenConsumerTest >> testSessionLimitCapsEveryDay [

	self
		assert: (self
			 sharesOf: (self sessionLimitedConsumer
				  week: 70;
				  yourself)
			 from: '2026-12-01T10:00:00+00:00')
		equals: {
			(23 / 2).
			14.
			4 }
]

{ #category : 'tests - session limit' }
TokenConsumerTest >> testSessionLimitMovesTheExcessToTheOtherDays [
	"29 percents left: Tuesday would get 11.6 but its sessions burn only 11.5; the 17.5 left are split 14 to 4 between Wednesday and Thursday."

	self
		assert: (self
			 sharesOf: (self sessionLimitedConsumer
				  week: 71;
				  yourself)
			 from: '2026-12-01T10:00:00+00:00')
		equals: {
			(23 / 2).
			(245 / 18).
			(35 / 9) }
]

{ #category : 'tests' }
TokenConsumerTest >> testSessionRemaining [

	self assert: self consumer sessionRemaining equals: 60
]

{ #category : 'tests - session limit' }
TokenConsumerTest >> testSessionsToBurnIsTheBurnInFullSessions [

	self assert: (self sessionLimitedConsumer sessionsToBurn: 14) equals: 14 / 5
]

{ #category : 'tests - session limit' }
TokenConsumerTest >> testSessionsToBurnWithoutSessionShareIsNil [

	self assert: (self dayOnlyConsumer sessionsToBurn: 14) isNil
]

{ #category : 'tests - pace' }
TokenConsumerTest >> testStuckAtPaceIsWhenFullSessionsCanNoLongerCatchUp [
	"On Thursday at 10:00, the pace reaches 96 and the 2 hours left burn 4 more with full sessions: 100. After, it is too late."

	self assert: (self pacedConsumer stuckAtPaceFrom: self now) equals: (DateAndTime fromString: '2026-12-03T10:00:00+00:00')
]

{ #category : 'tests - pace' }
TokenConsumerTest >> testStuckAtPaceWhenThePaceBurnsEverythingIsNil [

	self assert: (self pacedConsumer
		 week: 85;
		 stuckAtPaceFrom: self now) isNil
]

{ #category : 'tests - pace' }
TokenConsumerTest >> testStuckAtPaceWithoutSessionShareIsNil [

	self assert: ((self pacedConsumer
		  sessionShare: nil;
		  yourself) stuckAtPaceFrom: self now) isNil
]

{ #category : 'tests - session limit' }
TokenConsumerTest >> testSummaryAtGivesTheLatestStart [

	self
		assert: (self sessionLimitedConsumer
			 week: 80;
			 summaryStringAt: self now) lines third
		equals: 'Latest start with full sessions: Tuesday 2026-12-01 at 20:00.'
]

{ #category : 'tests - session limit' }
TokenConsumerTest >> testSummaryAtReportsTheLostPercents [

	self
		assert: (self sessionLimitedConsumer
			 week: 70;
			 summaryStringAt: self now) lines third
		equals: 'Lost at the reset: 0.5%, more than the sessions left can burn.'
]

{ #category : 'tests - pace' }
TokenConsumerTest >> testSummaryAtTellsWhenThePaceBurnsEverything [

	self
		assert: (self pacedConsumer
			 week: 85;
			 summaryStringAt: self now) lines last
		equals: 'At your pace (1.3% per active hour), the week is fully burnt before the reset.'
]

{ #category : 'tests - pace' }
TokenConsumerTest >> testSummaryAtTellsWhenThePaceGetsStuck [

	self
		assert: (self pacedConsumer summaryStringAt: self now) lines last
		equals: 'At your pace (1% per active hour), you can no longer burn everything from Thursday 2026-12-03 at 10:00.'
]

{ #category : 'tests - session limit' }
TokenConsumerTest >> testSummaryAtWithoutSessionShareIsTheSummary [

	self assert: (self dayOnlyConsumer summaryStringAt: self now) equals: self dayOnlyConsumer summaryString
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

{ #category : 'tests - pace' }
TokenConsumerTest >> testWeekAtPaceGivesTheConsumptionAtTheEndOfEachDay [

	self assert: ((self pacedConsumer weekAtPaceFrom: self now) collect: [ :each | each value ] as: Array) equals: #( 80 94 98 )
]

{ #category : 'tests - pace' }
TokenConsumerTest >> testWeekAtPaceNeverGoesOverAHundred [

	self
		assert: ((self pacedConsumer
			  week: 95;
			  weekAtPaceFrom: self now) collect: [ :each | each value ] as: Array) last
		equals: 100
]

{ #category : 'tests - session limit' }
TokenConsumerTest >> testWeekLostWhenTheSessionsCannotBurnEverything [

	self
		assert: (self sessionLimitedConsumer
			 week: 70;
			 weekLostFrom: self now)
		equals: 1 / 2
]

{ #category : 'tests - session limit' }
TokenConsumerTest >> testWeekMinimumsAreWhatTheNextDaysCannotBurn [

	self
		assert: ((self sessionLimitedConsumer
			  week: 80;
			  weekMinimumsFrom: self now) collect: [ :each | each value ] as: Array)
		equals: #( 82 96 100 )
]

{ #category : 'tests - session limit' }
TokenConsumerTest >> testWeekMinimumsNeverGoBelowTheConsumption [

	self
		assert: ((self dayOnlyConsumer
			  week: 70;
			  sessionShare: 100;
			  weekMinimumsFrom: self now) collect: [ :each | each value ] as: Array)
		equals: #( 70 70 100 )
]

{ #category : 'tests - session limit' }
TokenConsumerTest >> testWeekMinimumsWithoutSessionShareAreUnknown [

	self assert: ((self dayOnlyConsumer weekMinimumsFrom: self now) allSatisfy: [ :each | each value isNil ])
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

{ #category : 'tests - advice' }
TokenConsumerTest >> testWorkStringIsTheTimeAtFullSessionSpeed [

	self assert: (self pacedConsumer workStringFor: 64 / 5) equals: '6h24'
]

{ #category : 'tests - advice' }
TokenConsumerTest >> testWorkStringOfLessThanAnHour [

	self assert: (self pacedConsumer workStringFor: 1) equals: '0h30'
]

{ #category : 'tests - advice' }
TokenConsumerTest >> testWorkStringWithoutSessionShareIsNil [

	self assert: (self dayOnlyConsumer workStringFor: 10) isNil
]
