"
I check that a `TokenProfile` builds the right `TokenConsumer` (weekly reset, night, session kept or dropped) on Tuesday 2026-12-01 10:00, and takes what a `TokenUsageReader` reported.
"
Class {
	#name : 'TokenProfileTest',
	#superclass : 'TestCase',
	#category : 'TokenBudget-UI-Tests',
	#package : 'TokenBudget-UI-Tests'
}

{ #category : 'running' }
TokenProfileTest >> now [

	^ DateAndTime fromString: '2026-12-01T10:00:00+00:00'
]

{ #category : 'running' }
TokenProfileTest >> profile [

	^ (TokenProfile named: 'work')
		  weekResetsEvery: #Monday at: '21:00';
		  week: 70;
		  yourself
]

{ #category : 'tests' }
TokenProfileTest >> testConsumerAtDropsAnEndedSession [

	| profile |
	profile := self profile.
	profile session: 30 resetAt: self now - 1 hour.
	self deny: (profile consumerAt: self now) hasSession
]

{ #category : 'tests' }
TokenProfileTest >> testConsumerAtKeepsACurrentSession [

	| profile consumer |
	profile := self profile.
	profile session: 30 resetAt: self now + 2 hours.
	consumer := profile consumerAt: self now.
	self assert: consumer sessionConsumed equals: 30.
	self assert: consumer sessionResetAt equals: self now + 2 hours
]

{ #category : 'tests' }
TokenProfileTest >> testConsumerAtUsesTheNight [

	| profile consumer |
	profile := self profile.
	profile nightFrom: '23:00' hours: 9.
	consumer := profile consumerAt: self now.
	self assert: consumer inactiveStart equals: (Time hour: 23 minute: 0 second: 0).
	self assert: consumer inactiveLength equals: 9 hours
]

{ #category : 'tests' }
TokenProfileTest >> testConsumerAtUsesTheSessionShare [

	| profile |
	profile := self profile.
	profile sessionShare: 12.
	self assert: (profile consumerAt: self now) sessionShare equals: 12
]

{ #category : 'tests' }
TokenProfileTest >> testConsumerAtUsesTheWeekConsumption [

	self assert: (self profile consumerAt: self now) weekConsumed equals: 70
]

{ #category : 'tests' }
TokenProfileTest >> testConsumerAtUsesTheWeeklyReset [

	self assert: (self profile consumerAt: self now) weekResetAt equals: (DateAndTime fromString: '2026-12-07T21:00:00+00:00')
]

{ #category : 'tests' }
TokenProfileTest >> testConsumerAtWithoutSession [

	self deny: (self profile consumerAt: self now) hasSession
]

{ #category : 'tests' }
TokenProfileTest >> testDefaultIsNotAutoFilled [

	self deny: (TokenProfile named: 'p') autoFill
]

{ #category : 'tests' }
TokenProfileTest >> testDefaultNightIsFrom22For10Hours [

	| consumer |
	consumer := (TokenProfile named: 'p') consumerAt: self now.
	self assert: consumer inactiveStart equals: (Time hour: 22 minute: 0 second: 0).
	self assert: consumer inactiveLength equals: 10 hours
]

{ #category : 'tests' }
TokenProfileTest >> testDefaultSessionShareIsUnknown [

	self assert: (TokenProfile named: 'p') sessionShare isNil
]

{ #category : 'tests' }
TokenProfileTest >> testDefaultUsageFileIsTheClaudeCapture [

	self assert: (TokenProfile named: 'p') usageFile equals: (FileLocator home / '.claude' / 'token-usage.json') fullName
]

{ #category : 'tests' }
TokenProfileTest >> testUpdateFromUsageKeepsTheMissingSession [

	| profile |
	profile := self profile.
	profile session: 30 resetAt: self now.
	profile updateFromUsage: self usageWithWeekOnly.
	self assert: profile sessionConsumed equals: 30
]

{ #category : 'tests' }
TokenProfileTest >> testUpdateFromUsageKeepsTheTypedSessionShareWithoutEstimate [

	| profile |
	profile := self profile.
	profile sessionShare: 8.
	profile updateFromUsage: self usageWithWeekOnly.
	self assert: profile sessionShare equals: 8
]

{ #category : 'tests' }
TokenProfileTest >> testUpdateFromUsageSetsTheSession [

	| profile usage |
	profile := self profile.
	usage := self usageWithWeekOnly.
	usage session: 23.5 resetAt: self now + 3 hours.
	profile updateFromUsage: usage.
	self assert: profile sessionConsumed equals: 23.5.
	self assert: profile sessionResetAt equals: self now + 3 hours
]

{ #category : 'tests' }
TokenProfileTest >> testUpdateFromUsageSetsTheSessionShare [

	| profile usage |
	profile := self profile.
	usage := self usageWithWeekOnly.
	usage sessionShare: 12.
	profile updateFromUsage: usage.
	self assert: profile sessionShare equals: 12
]

{ #category : 'tests' }
TokenProfileTest >> testUpdateFromUsageSetsTheWeek [

	| profile |
	profile := self profile.
	profile updateFromUsage: self usageWithWeekOnly.
	self assert: profile weekConsumed equals: 41.2.
	self assert: profile weekResetDay equals: #Tuesday.
	self assert: profile weekResetTime equals: '09:30'
]

{ #category : 'running' }
TokenProfileTest >> usageWithWeekOnly [

	^ TokenUsageReader new
		  week: 41.2 resetAt: (DateAndTime fromString: '2026-12-08T09:30:00');
		  yourself
]
