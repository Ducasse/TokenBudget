"
I check the profiles of a `TokenProfileStore`: the default one, adding, selecting, renaming and removing, and the STON round trip through a memory file system, so that the real preference file is never touched.
"
Class {
	#name : 'TokenProfileStoreTest',
	#superclass : 'TestCase',
	#category : 'TokenBudget-UI-Tests',
	#package : 'TokenBudget-UI-Tests'
}

{ #category : 'tests - errors' }
TokenProfileStoreTest >> testAddExistingNameRaisesError [

	self should: [ TokenProfileStore new addProfileNamed: 'Sunday weekly reset' ] raise: Error
]

{ #category : 'tests' }
TokenProfileStoreTest >> testAddProfileNamedSelectsIt [

	| store |
	store := TokenProfileStore new.
	store addProfileNamed: 'work'.
	self assert: store profileNames equals: #( 'Sunday weekly reset' 'Monday weekly reset' 'work' ).
	self assert: store selected name equals: 'work'
]

{ #category : 'tests' }
TokenProfileStoreTest >> testLoadFromMissingFileAnswersANewStore [

	self
		assert: (TokenProfileStore loadFrom: FileSystem memory / 'missing.ston') profileNames
		equals: #( 'Sunday weekly reset' 'Monday weekly reset' )
]

{ #category : 'tests' }
TokenProfileStoreTest >> testNewStoreHasTheWeeklyResetProfiles [

	| store |
	store := TokenProfileStore new.
	self assert: store profileNames equals: #( 'Sunday weekly reset' 'Monday weekly reset' ).
	self assert: (store profileNamed: 'Monday weekly reset') weekResetTime equals: '21:00'.
	self assert: store selected name equals: 'Sunday weekly reset'
]

{ #category : 'tests' }
TokenProfileStoreTest >> testRemoveSelectedSelectsTheFirstProfile [

	| store |
	store := TokenProfileStore new.
	store addProfileNamed: 'work'.
	store removeSelected.
	self assert: store profileNames equals: #( 'Sunday weekly reset' 'Monday weekly reset' ).
	self assert: store selected name equals: 'Sunday weekly reset'
]

{ #category : 'tests - errors' }
TokenProfileStoreTest >> testRemoveTheLastProfileRaisesError [

	| store |
	store := TokenProfileStore new.
	store removeSelected.
	self should: [ store removeSelected ] raise: Error
]

{ #category : 'tests' }
TokenProfileStoreTest >> testRenameSelected [

	| store |
	store := TokenProfileStore new.
	store renameSelected: 'home'.
	self assert: store profileNames equals: #( 'home' 'Monday weekly reset' ).
	self assert: store selected name equals: 'home'
]

{ #category : 'tests - errors' }
TokenProfileStoreTest >> testRenameToAnExistingNameRaisesError [

	| store |
	store := TokenProfileStore new.
	store addProfileNamed: 'work'.
	self should: [ store renameSelected: 'Monday weekly reset' ] raise: Error
]

{ #category : 'tests' }
TokenProfileStoreTest >> testSaveAndLoadKeepsTheProfiles [

	| file store loaded |
	file := FileSystem memory / 'prefs' / 'profiles.ston'.
	store := TokenProfileStore new.
	(store addProfileNamed: 'work')
		weekResetsEvery: #Monday at: '21:00';
		week: 72;
		session: 25 resetAt: (DateAndTime fromString: '2026-12-01T12:00:00+01:00').
	store saveTo: file.
	loaded := TokenProfileStore loadFrom: file.
	self assert: loaded profileNames equals: #( 'Sunday weekly reset' 'Monday weekly reset' 'work' ).
	self assert: loaded selected name equals: 'work'.
	self assert: loaded selected weekResetDay equals: #Monday.
	self assert: loaded selected weekConsumed equals: 72.
	self assert: loaded selected sessionResetAt equals: (DateAndTime fromString: '2026-12-01T12:00:00+01:00')
]

{ #category : 'tests' }
TokenProfileStoreTest >> testSelectNamed [

	| store |
	store := TokenProfileStore new.
	store selectNamed: 'Monday weekly reset'.
	self assert: store selected name equals: 'Monday weekly reset'
]
