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

	self should: [ TokenProfileStore new addProfileNamed: 'Default' ] raise: Error
]

{ #category : 'tests' }
TokenProfileStoreTest >> testAddProfileNamedSelectsIt [

	| store |
	store := TokenProfileStore new.
	store addProfileNamed: 'work'.
	self assert: store profileNames equals: #( 'Default' 'work' ).
	self assert: store selected name equals: 'work'
]

{ #category : 'tests' }
TokenProfileStoreTest >> testLoadFromMissingFileAnswersANewStore [

	self assert: (TokenProfileStore loadFrom: FileSystem memory / 'missing.ston') profileNames equals: #( 'Default' )
]

{ #category : 'tests' }
TokenProfileStoreTest >> testNewStoreHasADefaultSelectedProfile [

	| store |
	store := TokenProfileStore new.
	self assert: store profileNames equals: #( 'Default' ).
	self assert: store selected name equals: 'Default'
]

{ #category : 'tests' }
TokenProfileStoreTest >> testRemoveSelectedSelectsTheFirstProfile [

	| store |
	store := TokenProfileStore new.
	store addProfileNamed: 'work'.
	store removeSelected.
	self assert: store profileNames equals: #( 'Default' ).
	self assert: store selected name equals: 'Default'
]

{ #category : 'tests - errors' }
TokenProfileStoreTest >> testRemoveTheLastProfileRaisesError [

	self should: [ TokenProfileStore new removeSelected ] raise: Error
]

{ #category : 'tests' }
TokenProfileStoreTest >> testRenameSelected [

	| store |
	store := TokenProfileStore new.
	store renameSelected: 'home'.
	self assert: store profileNames equals: #( 'home' ).
	self assert: store selected name equals: 'home'
]

{ #category : 'tests - errors' }
TokenProfileStoreTest >> testRenameToAnExistingNameRaisesError [

	| store |
	store := TokenProfileStore new.
	store addProfileNamed: 'work'.
	self should: [ store renameSelected: 'Default' ] raise: Error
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
	self assert: loaded profileNames equals: #( 'Default' 'work' ).
	self assert: loaded selected name equals: 'work'.
	self assert: loaded selected weekResetDay equals: #Monday.
	self assert: loaded selected weekConsumed equals: 72.
	self assert: loaded selected sessionResetAt equals: (DateAndTime fromString: '2026-12-01T12:00:00+01:00')
]

{ #category : 'tests' }
TokenProfileStoreTest >> testSelectNamed [

	| store |
	store := TokenProfileStore new.
	store addProfileNamed: 'work'.
	store selectNamed: 'Default'.
	self assert: store selected name equals: 'Default'
]
