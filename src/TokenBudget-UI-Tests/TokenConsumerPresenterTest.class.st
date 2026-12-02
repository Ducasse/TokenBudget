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

{ #category : 'tests' }
TokenConsumerPresenterTest >> profileBar [

	^ presenter layout presenters detect: [ :each |
		  (each isKindOf: SpBoxLayout) and: [ each presenters includes: presenter profileList ] ]
]

{ #category : 'running' }
TokenConsumerPresenterTest >> setUp [

	super setUp.
	file := FileSystem memory / 'prefs' / 'profiles.ston'.
	store := TokenProfileStore new.
	store selected
		weekResetsEvery: #Monday at: '21:00';
		autoFill: false;
		week: 50.
	usage := TokenUsageReader new.
	presenter := self newPresenter
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testAddProfileNamedSelectsIt [

	presenter addProfileNamed: 'work'.
	self assert: presenter profileList items asArray equals: #( 'Sunday weekly reset' 'Monday weekly reset' 'work' ).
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

{ #category : 'tests - session share' }
TokenConsumerPresenterTest >> testCheckingAutoFillShowsTheEstimatedSessionShare [

	usage
		week: 41.2 resetAt: nil;
		sessionShare: 61 / 5.
	presenter autoFillCheckBox state: true.
	self assert: presenter sessionShareInput text equals: '12.2'
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testCheckingAutoFillTakesClaudeUsage [

	usage week: 41.2 resetAt: nil.
	presenter autoFillCheckBox state: true.
	self assert: presenter weekInput number equals: 41.2.
	self assert: (TokenProfileStore loadFrom: file) selected weekConsumed equals: 41.2
]

{ #category : 'tests - session share' }
TokenConsumerPresenterTest >> testCheckingAutoFillTellsWhenTheSessionShareIsRough [

	usage
		week: 50 resetAt: nil;
		roughSessionShare: 5.
	presenter autoFillCheckBox state: true.
	self assert: (presenter usageLabel label includesSubstring: 'rough')
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testCheckingAutoFillWithNoCaptureKeepsTheTypedValues [

	presenter weekInput number: 70.
	presenter autoFillCheckBox state: true.
	self assert: presenter weekInput number equals: 70.
	self assert: presenter usageLabel label equals: 'Nothing captured from Claude Code yet: the typed values are used.'
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testDayColumnFitsTheLongestDay [

	self assert: presenter planTable columns first width > (StandardFonts defaultFont widthOfString: 'Wednesday 2026-12-30')
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testHideProfileCheckBoxIsRightOfRemove [

	self assert: self profileBar presenters last identicalTo: presenter hideProfileCheckBox.
	self assert: (self profileBar presenters at: self profileBar presenters size - 1) identicalTo: presenter removeButton
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testHideProfileCheckBoxIsStyledToItsLabel [

	self assert: (presenter hideProfileCheckBox styles includes: 'hideProfile')
]

{ #category : 'tests - hiding the profile' }
TokenConsumerPresenterTest >> testHidingTheProfileAlsoHidesTheDayTable [

	presenter hideProfileCheckBox state: true.
	self deny: (presenter layout presenters includes: presenter planTable)
]

{ #category : 'tests - hiding the profile' }
TokenConsumerPresenterTest >> testHidingTheProfileKeepsTheProfileBar [

	presenter hideProfileCheckBox state: true.
	presenter addProfileNamed: 'work'.
	self assert: presenter profileList selectedItem equals: 'work'
]

{ #category : 'tests - hiding the profile' }
TokenConsumerPresenterTest >> testHidingTheProfileRemovesItsInformation [

	presenter hideProfileCheckBox state: true.
	self deny: (presenter layout presenters includes: presenter profileInfo)
]

{ #category : 'tests - hiding the profile' }
TokenConsumerPresenterTest >> testHidingTheProfileShrinksTheWindow [

	| window height tableHeight |
	window := presenter open.
	[
		height := window adapter extent y.
		tableHeight := presenter planTable adapter extent y.
		presenter hideProfileCheckBox state: true.
		self assert: window adapter extent y equals: height - presenter profileInfoHeight - tableHeight.
		presenter hideProfileCheckBox state: false.
		self assert: window adapter extent y equals: height ] ensure: [ window close ]
]

{ #category : 'tests - world menu' }
TokenConsumerPresenterTest >> testIsInTheLibraryMenu [

	| library |
	library := (PragmaMenuBuilder pragmaKeyword: #worldMenu model: nil) menuSpec items detect: [ :each | each name = #Tools ].
	self assert: (library subMenu items anySatisfy: [ :each | each label = 'Token budget' ])
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testListsTheWeeklyResetProfiles [

	self assert: presenter profileList items asArray equals: #( 'Sunday weekly reset' 'Monday weekly reset' )
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testNewApplicationDefinesTheHideProfileStyle [

	self assert: (TokenConsumerPresenter styleSheetString includesSubstring: '.hideProfile')
]

{ #category : 'tests - hiding the profile' }
TokenConsumerPresenterTest >> testProfileInformationIsShownByDefault [

	self deny: presenter hideProfileCheckBox state.
	self assert: (presenter layout presenters includes: presenter profileInfo)
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testRemoveSelectedProfile [

	presenter addProfileNamed: 'work'.
	presenter removeSelectedProfile.
	self assert: presenter profileList items asArray equals: #( 'Sunday weekly reset' 'Monday weekly reset' ).
	self assert: presenter weekInput number equals: 50
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testRenameSelectedProfile [

	presenter renameSelectedProfile: 'home'.
	self assert: presenter profileList items asArray equals: #( 'home' 'Monday weekly reset' ).
	self assert: presenter profileList selectedItem equals: 'home'
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testRunButtonTakesTheWidthOfItsRow [

	self assert: presenter layout presenters third identicalTo: presenter runButton.
	self deny: (presenter layout constraintsFor: presenter runButton) isExpand
]

{ #category : 'tests - session share' }
TokenConsumerPresenterTest >> testRunKeepsTheShownRoughSessionShare [

	usage
		week: 50 resetAt: nil;
		roughSessionShare: 61 / 5.
	presenter autoFillCheckBox state: true.
	presenter autoFillCheckBox state: false.
	presenter run.
	self assert: store selected sessionShare equals: 61 / 5.
	self assert: store selected isSessionShareRough
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testRunKeepsTheTypedSession [

	presenter sessionInput text: '25'.
	presenter sessionResetInput text: '12:00'.
	presenter run.
	self assert: store selected sessionConsumed equals: 25.
	self assert: store selected sessionResetAt equals: (DateAndTime fromString: '2026-12-01T12:00:00+00:00')
]

{ #category : 'tests - advice' }
TokenConsumerPresenterTest >> testRunPlansTheWholeWeek [

	presenter run.
	self assert: (((self planColumn: 2) inject: 0 into: [ :sum :each | sum + each ]) closeTo: 50)
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testRunPutsAPassedSessionResetOnTheNextDay [

	presenter sessionInput text: '25'.
	presenter sessionResetInput text: '09:00'.
	presenter run.
	self assert: store selected sessionResetAt equals: (DateAndTime fromString: '2026-12-02T09:00:00+00:00')
]

{ #category : 'tests - session share' }
TokenConsumerPresenterTest >> testRunSavesTheTypedSessionShare [

	presenter sessionShareInput text: '12'.
	presenter run.
	self assert: (TokenProfileStore loadFrom: file) selected sessionShare equals: 12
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

{ #category : 'tests - session share' }
TokenConsumerPresenterTest >> testRunWithAChangedSessionShareMakesItTyped [

	usage
		week: 50 resetAt: nil;
		roughSessionShare: 61 / 5.
	presenter autoFillCheckBox state: true.
	presenter autoFillCheckBox state: false.
	presenter sessionShareInput text: '9'.
	presenter run.
	self assert: store selected sessionShare equals: 9.
	self deny: store selected isSessionShareRough
]

{ #category : 'tests - session share' }
TokenConsumerPresenterTest >> testRunWithAPreciseSessionShareDoesNotMarkTheWork [

	presenter sessionShareInput text: '5'.
	presenter run.
	self assert: ((self planColumn: 3) noneSatisfy: [ :work | work first = $~ ])
]

{ #category : 'tests - session share' }
TokenConsumerPresenterTest >> testRunWithARoughSessionShareMarksTheWorkAsApproximate [

	usage
		week: 50 resetAt: nil;
		roughSessionShare: 5.
	presenter autoFillCheckBox state: true.
	presenter run.
	self assert: ((self planColumn: 3) allSatisfy: [ :work | work first = $~ ])
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testRunWithAnEmptySessionLeavesItUnknown [

	presenter sessionInput text: ''.
	presenter run.
	self assert: store selected sessionConsumed isNil
]

{ #category : 'tests - session share' }
TokenConsumerPresenterTest >> testRunWithAnEmptySessionShareLeavesItUnknown [

	presenter sessionShareInput text: ''.
	presenter run.
	self assert: store selected sessionShare isNil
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

{ #category : 'tests - advice' }
TokenConsumerPresenterTest >> testRunWithSessionShareGivesTheWorkOfEachDay [

	| consumer |
	presenter sessionShareInput text: '5'.
	presenter run.
	consumer := store selected consumerAt: self now.
	self assert: (self planColumn: 3) equals: ((self planColumn: 2) collect: [ :burn | consumer workStringFor: burn ])
]

{ #category : 'tests - advice' }
TokenConsumerPresenterTest >> testRunWithSessionShareShowsTheAdvice [

	presenter sessionShareInput text: '5'.
	presenter run.
	self assert: presenter summaryText text asString equals: ((store selected consumerAt: self now) adviceStringAt: self now)
]

{ #category : 'tests - hiding the profile' }
TokenConsumerPresenterTest >> testRunWithTheProfileHiddenStillFillsTheDayTable [

	presenter sessionShareInput text: '5'.
	presenter hideProfileCheckBox state: true.
	presenter run.
	presenter hideProfileCheckBox state: false.
	self assert: presenter planTable items isNotEmpty
]

{ #category : 'tests - hiding the profile' }
TokenConsumerPresenterTest >> testRunWithTheProfileHiddenUsesItsFields [

	presenter sessionShareInput text: '5'.
	presenter hideProfileCheckBox state: true.
	presenter run.
	self assert: store selected sessionShare equals: 5.
	self assert: (presenter planTable items allSatisfy: [ :row | row third isNotNil ])
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testRunWithoutAutoFillIgnoresClaudeUsage [

	usage week: 41.2 resetAt: nil.
	presenter run.
	self assert: store selected weekConsumed equals: 50
]

{ #category : 'tests - advice' }
TokenConsumerPresenterTest >> testRunWithoutSessionShareGivesNoWork [

	presenter run.
	self assert: ((self planColumn: 3) allSatisfy: [ :each | each isNil ])
]

{ #category : 'tests - advice' }
TokenConsumerPresenterTest >> testRunWithoutSessionShareTellsHowToGetIt [

	presenter run.
	self
		assert: presenter summaryText text asString lines last
		equals:
		'Type how much of the week a full session burns (Session = week %), or check Fill from Claude Code, to get hours of work and the last moment to work more.'
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testSelectingAProfileShowsIt [

	(store addProfileNamed: 'work') week: 10.
	presenter := self newPresenter.
	self assert: presenter weekInput number equals: 10.
	presenter profileList selectItem: 'Sunday weekly reset'.
	self assert: presenter weekInput number equals: 50.
	self assert: store selected name equals: 'Sunday weekly reset'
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

{ #category : 'tests - hiding the profile' }
TokenConsumerPresenterTest >> testShowingTheProfileAgainPutsItBackInPlace [

	| layout position |
	layout := presenter layout.
	position := layout presenters indexOf: presenter profileInfo.
	presenter hideProfileCheckBox state: true.
	presenter hideProfileCheckBox state: false.
	self assert: presenter layout identicalTo: layout.
	self assert: (layout presenters indexOf: presenter profileInfo) equals: position.
	self assert: (layout constraintsFor: presenter profileInfo) height equals: presenter profileInfoHeight
]

{ #category : 'tests - hiding the profile' }
TokenConsumerPresenterTest >> testShowingTheProfileAgainPutsTheDayTableBackInPlace [

	| layout position |
	layout := presenter layout.
	position := layout presenters indexOf: presenter planTable.
	presenter hideProfileCheckBox state: true.
	presenter hideProfileCheckBox state: false.
	self assert: (layout presenters indexOf: presenter planTable) equals: position.
	self assert: (layout constraintsFor: presenter planTable) isExpand
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testShowsTheDefaultNight [

	self assert: presenter nightStartInput text equals: '22:00'.
	self assert: presenter nightHoursInput number equals: 10
]

{ #category : 'tests' }
TokenConsumerPresenterTest >> testShowsTheSelectedProfile [

	self assert: presenter profileList selectedItem equals: 'Sunday weekly reset'.
	self assert: presenter weekInput number equals: 50.
	self assert: presenter resetDayList selectedItem equals: #Monday.
	self assert: presenter resetTimeInput text equals: '21:00'
]
