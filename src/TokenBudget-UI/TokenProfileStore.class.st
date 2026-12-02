"
I keep the named `TokenProfile`s of the token planner and which one is selected, and save them as a STON preference file (`saveTo:`, `loadFrom:`, by default `defaultFile`).

## Examples

```
TokenConsumerPresenter exampleRun
```

## Design Rationale

- I always hold at least one profile, so that the tool always has one to show: a new store starts with the presets `TokenProfile class>>sundayWeeklyReset` (selected) and `TokenProfile class>>mondayWeeklyReset`, and removing the last profile is an error.
- Names are unique and identify the selected profile, which keeps the saved file simple.

## Usage

`TokenConsumerPresenter class>>open` loads me with `loadDefault`; the presenter is my model user: it selects, adds, renames and removes profiles, and saves me after each change and each run. I am mutable and not meant to be shared between threads.
"
Class {
	#name : 'TokenProfileStore',
	#superclass : 'Object',
	#instVars : [
		'profiles',
		'selectedName'
	],
	#category : 'TokenBudget-UI',
	#package : 'TokenBudget-UI'
}

{ #category : 'defaults' }
TokenProfileStore class >> defaultFile [
	"Answer the STON preference file where the tool keeps the profiles."

	^ FileLocator preferences / 'pharo' / 'TokenBudget' / 'profiles.ston'
]

{ #category : 'instance creation' }
TokenProfileStore class >> loadDefault [

	^ self loadFrom: self defaultFile
]

{ #category : 'instance creation' }
TokenProfileStore class >> loadFrom: aFileReference [
	"Answer the store saved in aFileReference, or a new store when the file does not exist yet."

	aFileReference exists ifFalse: [ ^ self new ].
	^ aFileReference readStreamDo: [ :stream | STON fromStream: stream ]
]

{ #category : 'accessing' }
TokenProfileStore >> addProfileNamed: aString [
	"Add a profile named aString with the default settings, select it and answer it."

	| profile |
	self ensureNewName: aString.
	profile := TokenProfile named: aString.
	profiles add: profile.
	selectedName := aString.
	^ profile
]

{ #category : 'private' }
TokenProfileStore >> ensureNewName: aString [

	(self profileNames includes: aString) ifTrue: [ self error: ('A profile named {1} already exists' format: { aString }) ]
]

{ #category : 'initialization' }
TokenProfileStore >> initialize [

	super initialize.
	profiles := OrderedCollection with: TokenProfile sundayWeeklyReset with: TokenProfile mondayWeeklyReset.
	selectedName := profiles first name
]

{ #category : 'accessing' }
TokenProfileStore >> profileNamed: aString [

	^ profiles detect: [ :each | each name = aString ]
]

{ #category : 'accessing' }
TokenProfileStore >> profileNames [

	^ profiles collect: [ :each | each name ] as: Array
]

{ #category : 'accessing' }
TokenProfileStore >> removeSelected [
	"Remove the selected profile and select the first one left. A store always keeps one profile."

	profiles size = 1 ifTrue: [ ^ self error: 'The last profile cannot be removed' ].
	profiles remove: self selected.
	selectedName := profiles first name
]

{ #category : 'accessing' }
TokenProfileStore >> renameSelected: aString [

	self ensureNewName: aString.
	self selected name: aString.
	selectedName := aString
]

{ #category : 'saving' }
TokenProfileStore >> saveDefault [

	self saveTo: self class defaultFile
]

{ #category : 'saving' }
TokenProfileStore >> saveTo: aFileReference [
	"Write me in STON to aFileReference, replacing its contents and creating its folder when needed."

	aFileReference parent ensureCreateDirectory.
	aFileReference ensureDelete.
	aFileReference writeStreamDo: [ :stream | STON put: self onStreamPretty: stream ]
]

{ #category : 'accessing' }
TokenProfileStore >> selectNamed: aString [

	selectedName := (self profileNamed: aString) name
]

{ #category : 'accessing' }
TokenProfileStore >> selected [

	^ self profileNamed: selectedName
]
