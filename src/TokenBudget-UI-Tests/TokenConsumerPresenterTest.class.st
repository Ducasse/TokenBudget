"
I check `TokenConsumerPresenter` without opening it, on a store saved in a memory file, a fixed moment (Tuesday 2026-12-01 10:00) and a usage reader I control: showing a profile, running the plan, saving, the auto-fill and the profile actions.
"
Class {
	#name : 'TokenConsumerPresenterTest',
	#superclass : 'TestCase',
	#instVars : [
		'store',
		'file',
		'usage',
		'presenter'
	],
	#category : 'TokenBudget-UI-Tests',
	#package : 'TokenBudget-UI-Tests'
}

{ #category : 'running' }
TokenConsumerPresenterTest >> newPresenter [

	^ (TokenConsumerPresenter newApplication: SpApplication new model: store)
		  file: file;
		  clock: [ self now ];
		  usageReader: [ :profile | usage ];
		  yourself
]

{ #category : 'running' }
TokenConsumerPresenterTest >> now [

	^ DateAndTime fromString: '2026-12-01T10:00:00+00:00'
]

{ #category : 'running' }
TokenConsumerPresenterTest >> planColumn: anIndex [

	^ presenter planTable items collect: [ :row | row at: anIndex ] as: Array
]

{ #category : 'running' }
TokenConsumerPresenterTest >> setUp [

	super setUp.
	file := FileSystem memory / 'prefs' / 'profiles.ston'.
	store := TokenProfileStore new.
	store selected
		weekResetsEvery: #Monday at: '21:00';
		week: 50.
	usage := TokenUsageReader new.
	presenter := self newPresenter
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testAddProfileNamedSelectsIt [

	presenter addProfileNamed: 'work'.
	self assert: presenter profileList items asArray equals: #( 'Default' 'work' ).
	self assert: presenter profileList selectedItem equals: 'work'
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testAutoFillIsSavedInTheProfile [

	presenter autoFillCheckBox state: true.
	presenter run.
	self assert: (TokenProfileStore loadFrom: file) selected autoFill
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testCheckingAutoFillSavesIt [

	presenter autoFillCheckBox state: true.
	self assert: (TokenProfileStore loadFrom: file) selected autoFill
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testCheckingAutoFillTakesClaudeUsage [

	usage week: 41.2 resetAt: nil.
	presenter autoFillCheckBox state: true.
	self assert: presenter weekInput number equals: 41.2.
	self assert: (TokenProfileStore loadFrom: file) selected weekConsumed equals: 41.2
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testCheckingAutoFillWithNoCaptureKeepsTheTypedValues [

	presenter weekInput number: 70.
	presenter autoFillCheckBox state: true.
	self assert: presenter weekInput number equals: 70.
	self assert: presenter usageLabel label equals: 'Nothing captured from Claude Code yet: the typed values are used.'
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testRemoveSelectedProfile [

	presenter addProfileNamed: 'work'.
	presenter removeSelectedProfile.
	self assert: presenter profileList items asArray equals: #( 'Default' ).
	self assert: presenter weekInput number equals: 50
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testRenameSelectedProfile [

	presenter renameSelectedProfile: 'home'.
	self assert: presenter profileList items asArray equals: #( 'home' ).
	self assert: presenter profileList selectedItem equals: 'home'
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testRunKeepsTheTypedSession [

	presenter sessionInput text: '25'.
	presenter sessionResetInput text: '12:00'.
	presenter run.
	self assert: store selected sessionConsumed equals: 25.
	self assert: store selected sessionResetAt equals: (DateAndTime fromString: '2026-12-01T12:00:00+00:00')
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testRunPutsAPassedSessionResetOnTheNextDay [

	presenter sessionInput text: '25'.
	presenter sessionResetInput text: '09:00'.
	presenter run.
	self assert: store selected sessionResetAt equals: (DateAndTime fromString: '2026-12-02T09:00:00+00:00')
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testRunReachesAHundredPercentAtTheReset [

	presenter weekInput number: 70.
	presenter run.
	self assert: ((self planColumn: 3) last closeTo: 100)
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testRunSavesTheTypedValues [

	presenter weekInput number: 70.
	presenter resetDayList selectItem: #Sunday.
	presenter resetTimeInput text: '23:00'.
	presenter run.
	self assert: (TokenProfileStore loadFrom: file) selected weekConsumed equals: 70.
	self assert: (TokenProfileStore loadFrom: file) selected weekResetDay equals: #Sunday.
	self assert: (TokenProfileStore loadFrom: file) selected weekResetTime equals: '23:00'
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testRunShowsOneRowPerDayUntilTheReset [

	presenter run.
	self assert: (self planColumn: 1) equals: ((1 to: 7) collect: [ :day | Date year: 2026 month: 12 day: day ] as: Array)
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testRunSummarizesTheWeek [

	presenter run.
	self assert: presenter summaryLabel label equals: 'Week: 50% left, resets on Monday 2026-12-07 at 21:00.'
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testRunWithAnEmptySessionLeavesItUnknown [

	presenter sessionInput text: ''.
	presenter run.
	self assert: store selected sessionConsumed isNil
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testRunWithAutoFillAndNoCaptureKeepsTheTypedValues [

	presenter autoFillCheckBox state: true.
	presenter weekInput number: 70.
	presenter run.
	self assert: store selected weekConsumed equals: 70
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testRunWithAutoFillTakesClaudeUsage [

	usage week: 41.2 resetAt: nil.
	presenter autoFillCheckBox state: true.
	presenter run.
	self assert: store selected weekConsumed equals: 41.2.
	self assert: presenter weekInput number equals: 41.2
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testRunWithoutAutoFillIgnoresClaudeUsage [

	usage week: 41.2 resetAt: nil.
	presenter run.
	self assert: store selected weekConsumed equals: 50
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testSelectingAProfileShowsIt [

	(store addProfileNamed: 'work') week: 10.
	presenter := self newPresenter.
	self assert: presenter weekInput number equals: 10.
	presenter profileList selectItem: 'Default'.
	self assert: presenter weekInput number equals: 50.
	self assert: store selected name equals: 'Default'
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testSelectingAProfileWithAutoFillDoesNotFillIt [

	(store addProfileNamed: 'work')
		week: 10;
		autoFill: true.
	usage week: 41.2 resetAt: nil.
	presenter := self newPresenter.
	self assert: presenter weekInput number equals: 10
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testShowsTheDefaultNight [

	self assert: presenter nightStartInput text equals: '22:00'.
	self assert: presenter nightHoursInput number equals: 10
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testShowsTheSelectedProfile [

	self assert: presenter profileList selectedItem equals: 'Default'.
	self assert: presenter weekInput number equals: 50.
	self assert: presenter resetDayList selectedItem equals: #Monday.
	self assert: presenter resetTimeInput text equals: '21:00'
]
