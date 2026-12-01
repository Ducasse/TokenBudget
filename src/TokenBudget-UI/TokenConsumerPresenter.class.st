"
I am the tool to plan the weekly token budget of Claude day by day. I show the `TokenProfile`s of a `TokenProfileStore` (my model), the fields of the selected one, a Run button and the plan as a table: day, percents to burn and weekly percents reached.
Run (`run`) takes the fields, and when enabled what Claude Code reported (through a `TokenUsageReader`), into the selected profile, saves the store, and shows the plan of its `TokenConsumer`.

## Examples

```
TokenConsumerPresenter exampleRun
```

## Design Rationale

- The weekly reset and the night are kept in the profile, so that day after day only the weekly consumption (and optionally the session) is updated, or nothing at all with the auto-fill.
- Edits are taken into the profile when running, not when typed: switching profiles shows the saved values. Checking ""Fill from Claude Code"" is the exception: it fills and saves the profile at once, so the user sees what Claude Code reported without running.
- The file, the clock and the usage reader are replaceable (`file:`, `clock:`, `usageReader:`), so that the tool can work on memory files and fixed moments.

## Usage

The user opens me with `TokenConsumerPresenter open`, on the profiles of the preference file. I am a mutable presenter: one per window.

## Installation

1. Load the code, the planner, this tool and their tests, in a Pharo image:

```
Metacello new
	baseline: 'TokenBudget';
	repository: 'github://Ducasse/TokenBudget:master/src';
	load
```

2. For ""Fill from Claude Code"", make Claude Code copy its rate limits to the usage file of the profile, `~/.claude/token-usage.json` by default (`TokenProfile class>>defaultUsageFile`). Claude Code gives them only to its status line command, so add these lines to that script (the `statusLine` command in `~/.claude/settings.json`), after it has read its input with `input=$(cat)`:

```
if jq -e '.rate_limits' <<<""$input"" >/dev/null 2>&1; then
  capture=~/.claude/token-usage.json
  jq --argjson now ""$(date +%s)"" '{captured_at: $now, rate_limits: .rate_limits}' <<<""$input"" >""$capture.tmp"" \
    && mv ""$capture.tmp"" ""$capture""
fi
```

Or paste this prompt into a Claude Code session, which does step 2 (and step 1 when it can reach the Pharo image):

```
Set up the Pharo TokenBudget tool so that its ""Fill from Claude Code"" option works.

1. If you have a Pharo MCP server connected, check whether the class TokenConsumerPresenter exists in the image. If not, load it by evaluating:
   Metacello new baseline: 'TokenBudget'; repository: 'github://Ducasse/TokenBudget:master/src'; load
   Without a Pharo MCP server, skip this step and tell me to run that expression in a Pharo playground.

2. Make the Claude Code status line copy its rate limits to ~/.claude/token-usage.json, the file the tool reads.
   - Check that jq is installed (`command -v jq`); if not, stop and tell me to install it (e.g. `brew install jq`).
   - Read the statusLine entry of ~/.claude/settings.json.
   - If there is one and it runs a script file, add the snippet below to that script, right after the line that reads standard input into a variable (e.g. input=$(cat)), using that variable name instead of input. If it reads stdin differently, adapt it so stdin is read once into input first. Keep the rest of the script as it is: the snippet prints nothing.
   - If the statusLine is an inline command, or there is none, create ~/.claude/statusline.sh (executable) that reads input=$(cat), runs the snippet, and then prints what the status line showed before (or the model name: jq -r '.model.display_name' <<<""$input""), and point statusLine to it: { ""type"": ""command"", ""command"": ""~/.claude/statusline.sh"" }. Show me the change to settings.json before writing it.

   Snippet:
   if jq -e '.rate_limits' <<<""$input"" >/dev/null 2>&1; then
     capture=~/.claude/token-usage.json
     jq --argjson now ""$(date +%s)"" '{captured_at: $now, rate_limits: .rate_limits}' <<<""$input"" >""$capture.tmp"" \
       && mv ""$capture.tmp"" ""$capture""
   fi

3. Check it: pipe a sample input to the script and show me its output and ~/.claude/token-usage.json:
   echo '{""model"":{""display_name"":""Test""},""rate_limits"":{""five_hour"":{""used_percentage"":12,""resets_at"":1800000000},""seven_day"":{""used_percentage"":34,""resets_at"":1800300000}}}' | ~/.claude/statusline.sh
   The file must hold captured_at and rate_limits with five_hour and seven_day. The real values replace the sample at the next status line refresh. Rate limits are only reported for a Claude subscription (Pro or Max).

4. Tell me to open the tool with TokenConsumerPresenter open and to check ""Fill from Claude Code"".
```

The file is refreshed each time the status line is, and only for a Claude subscription: without one, Claude Code reports no rate limits and the typed values are used.

"
Class {
	#name : 'TokenConsumerPresenter',
	#superclass : 'SpPresenterWithModel',
	#instVars : [
		'profileList',
		'addButton',
		'renameButton',
		'removeButton',
		'resetDayList',
		'resetTimeInput',
		'nightStartInput',
		'nightHoursInput',
		'weekInput',
		'sessionInput',
		'sessionResetInput',
		'autoFillCheckBox',
		'usageFileInput',
		'usageLabel',
		'runButton',
		'summaryLabel',
		'planTable',
		'file',
		'clock',
		'usageReader'
	],
	#category : 'TokenBudget-UI',
	#package : 'TokenBudget-UI'
}

{ #category : 'examples' }
TokenConsumerPresenter class >> exampleRun [
	"Opens the tool on profiles kept in memory and shows the plan of a week half consumed."

	<example>
	| presenter |
	presenter := self instanceOnMemoryProfiles.
	presenter weekInput number: 50.
	presenter run.
	^ presenter open
]

{ #category : 'instances' }
TokenConsumerPresenter class >> instanceOnMemoryProfiles [
	"A tool on a new store saved in memory, so that trying it leaves the preference file untouched."

	<sampleInstance>
	^ (self newApplication: SpApplication new model: TokenProfileStore new)
		  file: FileSystem memory / 'profiles.ston';
		  yourself
]

{ #category : 'opening' }
TokenConsumerPresenter class >> open [
	"Open the tool on the profiles saved in the preference file."

	^ (self newApplication: SpApplication new model: TokenProfileStore loadDefault) open
]

{ #category : 'actions' }
TokenConsumerPresenter >> addProfile [

	(self request: 'Name of the new profile' initialAnswer: '' title: 'New profile') ifNotNil: [ :name |
		self withErrorsInformed: [ self addProfileNamed: name trimBoth ] ]
]

{ #category : 'actions' }
TokenConsumerPresenter >> addProfileNamed: aString [

	self model addProfileNamed: aString.
	self profilesChanged
]

{ #category : 'private' }
TokenConsumerPresenter >> autoFill: aProfile [

	| usage |
	usage := usageReader value: aProfile.
	usage isAvailable ifFalse: [
		usageLabel label: 'Nothing captured from Claude Code yet: the typed values are used.'.
		^ self ].
	aProfile updateFromUsage: usage.
	self showProfile.
	usageLabel label: (String streamContents: [ :stream |
		 stream nextPutAll: 'Filled from Claude Code'.
		 usage capturedAt ifNotNil: [ :captured |
			 stream nextPutAll: ', captured on '.
			 self printDayOf: captured asDate on: stream.
			 stream nextPutAll: ' at '.
			 stream nextPutAll: (self timeString: captured asLocal) ].
		 stream nextPut: $. ])
]

{ #category : 'private' }
TokenConsumerPresenter >> autoFillChanged: aBoolean [
	"When the user checks the auto-fill, take the fields and what Claude Code reported into the selected profile at once and save it. Showing a profile also sets the check box, to the value the profile already has: that change is ignored."

	| profile |
	profile := self model selected.
	profile autoFill = aBoolean ifTrue: [ ^ self ].
	self storeFieldsIn: profile at: clock value.
	aBoolean ifTrue: [ self autoFill: profile ].
	self save
]

{ #category : 'accessing' }
TokenConsumerPresenter >> autoFillCheckBox [

	^ autoFillCheckBox
]

{ #category : 'accessing' }
TokenConsumerPresenter >> clock: aBlock [
	"aBlock answers the current moment; tests give a fixed one."

	clock := aBlock
]

{ #category : 'initialization' }
TokenConsumerPresenter >> connectPresenters [

	profileList whenSelectedItemChangedDo: [ :name |
		name ifNotNil: [
			self model selectNamed: name.
			self showProfile ] ].
	autoFillCheckBox whenChangedDo: [ :checked | self autoFillChanged: checked ].
	self model ifNotNil: [ self refreshProfiles ]
]

{ #category : 'private' }
TokenConsumerPresenter >> dayString: aDate [

	^ String streamContents: [ :stream | self printDayOf: aDate on: stream ]
]

{ #category : 'layout' }
TokenConsumerPresenter >> defaultLayout [

	^ SpBoxLayout newTopToBottom
		  spacing: 5;
		  add: (SpBoxLayout newLeftToRight
			   spacing: 5;
			   add: profileList;
			   add: addButton expand: false;
			   add: renameButton expand: false;
			   add: removeButton expand: false;
			   yourself)
		  expand: false;
		  add: (SpGridLayout build: [ :builder |
			   builder
				   beColumnNotHomogeneous;
				   column: 2 expand: true;
				   rowSpacing: 5;
				   columnSpacing: 10;
				   add: 'Weekly reset';
				   add: (SpBoxLayout newLeftToRight
					    spacing: 5;
					    add: resetDayList;
					    add: resetTimeInput;
					    yourself);
				   nextRow;
				   add: 'Night from';
				   add: (SpBoxLayout newLeftToRight
					    spacing: 5;
					    add: nightStartInput;
					    add: nightHoursInput;
					    add: 'hours' expand: false;
					    yourself);
				   nextRow;
				   add: 'Week used %';
				   add: weekInput;
				   nextRow;
				   add: 'Session used %';
				   add: (SpBoxLayout newLeftToRight
					    spacing: 5;
					    add: sessionInput;
					    add: 'resets at' expand: false;
					    add: sessionResetInput;
					    yourself);
				   nextRow;
				   add: autoFillCheckBox;
				   add: usageFileInput;
				   nextRow ])
		  height: 160;
		  add: usageLabel expand: false;
		  add: runButton expand: false;
		  add: summaryLabel expand: false;
		  add: planTable;
		  yourself
]

{ #category : 'accessing' }
TokenConsumerPresenter >> file: aFileReference [

	file := aFileReference
]

{ #category : 'initialization' }
TokenConsumerPresenter >> initialize [

	super initialize.
	file := TokenProfileStore defaultFile.
	clock := [ DateAndTime now ].
	usageReader := [ :profile | TokenUsageReader fromFile: profile usageFile asFileReference ]
]

{ #category : 'initialization' }
TokenConsumerPresenter >> initializePlanPresenters [

	runButton := self newButton
		             label: 'Run';
		             action: [ self run ];
		             yourself.
	summaryLabel := self newLabel.
	planTable := self newEasyColumnView.
	planTable
		addColumn: (SpStringTableColumn title: 'Day' evaluated: [ :row | self dayString: row first ]);
		addColumn: (SpStringTableColumn title: 'Burn %' evaluated: [ :row | row second printShowingDecimalPlaces: 1 ]);
		addColumn: (SpStringTableColumn title: 'Week at %' evaluated: [ :row | row third printShowingDecimalPlaces: 1 ])
]

{ #category : 'initialization' }
TokenConsumerPresenter >> initializePresenters [

	self initializeProfilePresenters.
	self initializeSettingPresenters.
	self initializeUsagePresenters.
	self initializePlanPresenters
]

{ #category : 'initialization' }
TokenConsumerPresenter >> initializeProfilePresenters [

	profileList := self newDropList.
	addButton := self newButton
		             label: 'New';
		             action: [ self addProfile ];
		             yourself.
	renameButton := self newButton
		                label: 'Rename';
		                action: [ self renameProfile ];
		                yourself.
	removeButton := self newButton
		                label: 'Remove';
		                action: [ self removeProfile ];
		                yourself
]

{ #category : 'initialization' }
TokenConsumerPresenter >> initializeSettingPresenters [

	resetDayList := self newDropList
		                items: #( #Monday #Tuesday #Wednesday #Thursday #Friday #Saturday #Sunday );
		                display: [ :day | day asString ];
		                yourself.
	resetTimeInput := self newTextInput placeholder: 'HH:MM'.
	nightStartInput := self newTextInput placeholder: 'HH:MM'.
	nightHoursInput := self newNumberInput
		                   beInteger;
		                   minimum: 0;
		                   maximum: 23;
		                   yourself
]

{ #category : 'initialization' }
TokenConsumerPresenter >> initializeUsagePresenters [

	weekInput := self newNumberInput
		             beFloat;
		             minimum: 0;
		             maximum: 100;
		             yourself.
	sessionInput := self newTextInput placeholder: 'optional'.
	sessionResetInput := self newTextInput placeholder: 'HH:MM'.
	autoFillCheckBox := self newCheckBox label: 'Fill from Claude Code'.
	usageFileInput := self newTextInput.
	usageLabel := self newLabel
]

{ #category : 'initialization' }
TokenConsumerPresenter >> initializeWindow: aWindowPresenter [

	super initializeWindow: aWindowPresenter.
	aWindowPresenter
		title: 'Token budget';
		initialExtent: 560 @ 620
]

{ #category : 'accessing' }
TokenConsumerPresenter >> nightHoursInput [

	^ nightHoursInput
]

{ #category : 'accessing' }
TokenConsumerPresenter >> nightStartInput [

	^ nightStartInput
]

{ #category : 'accessing' }
TokenConsumerPresenter >> planTable [

	^ planTable
]

{ #category : 'private' }
TokenConsumerPresenter >> printDayOf: aDate on: aStream [

	aStream
		nextPutAll: aDate dayOfWeekName;
		space.
	aDate printOn: aStream format: #( 3 2 1 $- 1 1 2 )
]

{ #category : 'accessing' }
TokenConsumerPresenter >> profileList [

	^ profileList
]

{ #category : 'private' }
TokenConsumerPresenter >> profilesChanged [

	self save.
	self refreshProfiles
]

{ #category : 'private' }
TokenConsumerPresenter >> refreshProfiles [

	| name |
	name := self model selected name.
	profileList
		items: self model profileNames;
		selectItem: name.
	self showProfile
]

{ #category : 'actions' }
TokenConsumerPresenter >> removeProfile [

	(self confirm: ('Remove the profile {1}?' format: { self model selected name })) ifTrue: [
		self withErrorsInformed: [ self removeSelectedProfile ] ]
]

{ #category : 'actions' }
TokenConsumerPresenter >> removeSelectedProfile [

	self model removeSelected.
	self profilesChanged
]

{ #category : 'actions' }
TokenConsumerPresenter >> renameProfile [

	(self request: 'New name of the profile' initialAnswer: self model selected name title: 'Rename profile') ifNotNil: [ :name |
		self withErrorsInformed: [ self renameSelectedProfile: name trimBoth ] ]
]

{ #category : 'actions' }
TokenConsumerPresenter >> renameSelectedProfile: aString [

	self model renameSelected: aString.
	self profilesChanged
]

{ #category : 'accessing' }
TokenConsumerPresenter >> resetDayList [

	^ resetDayList
]

{ #category : 'accessing' }
TokenConsumerPresenter >> resetTimeInput [

	^ resetTimeInput
]

{ #category : 'private' }
TokenConsumerPresenter >> rowsOf: aTokenConsumer from: aDateAndTime [
	"Answer one row per day: its date, the percents to burn that day and the weekly percents reached at its end."

	| reached |
	reached := aTokenConsumer weekConsumed.
	^ (aTokenConsumer planFrom: aDateAndTime)
		  collect: [ :each |
			  reached := reached + each value.
			  {
				  each key.
				  each value.
				  reached } ]
		  as: Array
]

{ #category : 'actions' }
TokenConsumerPresenter >> run [
	"Take the fields (and, when enabled, what Claude Code reported) into the selected profile, save the profiles and show the plan until the weekly reset."

	| now profile consumer |
	now := clock value.
	profile := self model selected.
	self storeFieldsIn: profile at: now.
	profile autoFill ifTrue: [ self autoFill: profile ].
	self save.
	consumer := profile consumerAt: now.
	summaryLabel label: consumer summaryString.
	planTable items: (self rowsOf: consumer from: now)
]

{ #category : 'private' }
TokenConsumerPresenter >> save [

	self model saveTo: file
]

{ #category : 'accessing' }
TokenConsumerPresenter >> sessionInput [

	^ sessionInput
]

{ #category : 'private' }
TokenConsumerPresenter >> sessionPercent [
	"Answer the typed session percent, or nil when the field is empty: the session is optional."

	| text |
	text := sessionInput text trimBoth.
	text ifEmpty: [ ^ nil ].
	^ Number readFrom: text ifFail: [ nil ]
]

{ #category : 'private' }
TokenConsumerPresenter >> sessionResetAfter: aDateAndTime [

	| text |
	text := sessionResetInput text trimBoth.
	text ifEmpty: [ ^ nil ].
	^ TokenProfile next: text after: aDateAndTime
]

{ #category : 'accessing' }
TokenConsumerPresenter >> sessionResetInput [

	^ sessionResetInput
]

{ #category : 'private' }
TokenConsumerPresenter >> showProfile [
	"Fill the fields from the selected profile."

	| profile |
	profile := self model selected.
	resetDayList selectItem: profile weekResetDay.
	resetTimeInput text: profile weekResetTime.
	nightStartInput text: profile nightStart.
	nightHoursInput number: profile nightHours.
	weekInput number: profile weekConsumed.
	sessionInput text: (profile sessionConsumed ifNil: [ '' ] ifNotNil: [ :percent | percent printString ]).
	sessionResetInput text: (profile sessionResetAt ifNil: [ '' ] ifNotNil: [ :reset | self timeString: reset ]).
	autoFillCheckBox state: profile autoFill.
	usageFileInput text: profile usageFile
]

{ #category : 'private' }
TokenConsumerPresenter >> storeFieldsIn: aProfile at: aDateAndTime [

	aProfile
		weekResetsEvery: resetDayList selectedItem at: resetTimeInput text trimBoth;
		nightFrom: nightStartInput text trimBoth hours: nightHoursInput number;
		week: weekInput number;
		autoFill: autoFillCheckBox state;
		usageFile: usageFileInput text trimBoth;
		session: self sessionPercent resetAt: (self sessionResetAfter: aDateAndTime)
]

{ #category : 'accessing' }
TokenConsumerPresenter >> summaryLabel [

	^ summaryLabel
]

{ #category : 'private' }
TokenConsumerPresenter >> timeString: aDateAndTime [

	^ String streamContents: [ :stream | aDateAndTime asTime print24: true showSeconds: false on: stream ]
]

{ #category : 'accessing' }
TokenConsumerPresenter >> usageLabel [

	^ usageLabel
]

{ #category : 'accessing' }
TokenConsumerPresenter >> usageReader: aBlock [
	"aBlock answers a TokenUsageReader for the profile it receives."

	usageReader := aBlock
]

{ #category : 'accessing' }
TokenConsumerPresenter >> weekInput [

	^ weekInput
]

{ #category : 'private' }
TokenConsumerPresenter >> withErrorsInformed: aBlock [

	aBlock
		on: Error
		do: [ :error | self inform: error messageText ]
]
