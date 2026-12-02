"
I am the tool to plan the weekly token budget of Claude day by day. I show the `TokenProfile`s of a `TokenProfileStore` (my model), the fields of the selected one, a Run button, then what to do in words (`TokenConsumer>>adviceStringAt:`: a verdict on the pace of the week so far, and the work of today and tomorrow) and the hours of work to do each day until the weekly reset. Hours of work and the last moment to work more need the session share: without it, the advice keeps the verdict, gives the work in percents and tells how to give the share.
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

2. For ""Fill from Claude Code"", make Claude Code copy its rate limits to the usage file of the profile, `~/.claude/token-usage.json` by default (`TokenProfile class>>defaultUsageFile`), and append them to the history next to it, `~/.claude/token-usage-history.jsonl`, from which the session share is estimated. Claude Code gives them only to its status line command, so add these lines to that script (the `statusLine` command in `~/.claude/settings.json`), after it has read its input with `input=$(cat)`:

```
if jq -e '.rate_limits' <<<""$input"" >/dev/null 2>&1; then
  capture=~/.claude/token-usage.json
  line=$(jq -c --argjson now ""$(date +%s)"" '{captured_at: $now, rate_limits: .rate_limits}' <<<""$input"")
  percents='[.rate_limits.five_hour.used_percentage, .rate_limits.seven_day.used_percentage]'
  [ ""$(jq -c ""$percents"" <<<""$line"")"" != ""$(jq -c ""$percents"" ""$capture"" 2>/dev/null)"" ] \
    && printf '%s\n' ""$line"" >>~/.claude/token-usage-history.jsonl
  printf '%s\n' ""$line"" >""$capture.tmp"" && mv ""$capture.tmp"" ""$capture""
fi
```

Or paste this prompt into a Claude Code session, which does step 2 (and step 1 when it can reach the Pharo image):

```
Set up the Pharo TokenBudget tool so that its ""Fill from Claude Code"" option works.

1. If you have a Pharo MCP server connected, check whether the class TokenConsumerPresenter exists in the image. If not, load it by evaluating:
   Metacello new baseline: 'TokenBudget'; repository: 'github://Ducasse/TokenBudget:master/src'; load
   Without a Pharo MCP server, skip this step and tell me to run that expression in a Pharo playground.

2. Make the Claude Code status line copy its rate limits to ~/.claude/token-usage.json, the file the tool reads, and append them to ~/.claude/token-usage-history.jsonl when they change, the history from which the tool estimates how much of the week one session burns.
   - Check that jq is installed (`command -v jq`); if not, stop and tell me to install it (e.g. `brew install jq`).
   - Read the statusLine entry of ~/.claude/settings.json.
   - If there is one and it runs a script file, add the snippet below to that script, right after the line that reads standard input into a variable (e.g. input=$(cat)), using that variable name instead of input. If it reads stdin differently, adapt it so stdin is read once into input first. If the script already writes token-usage.json, replace those lines with the snippet. Keep the rest of the script as it is: the snippet prints nothing.
   - If the statusLine is an inline command, or there is none, create ~/.claude/statusline.sh (executable) that reads input=$(cat), runs the snippet, and then prints what the status line showed before (or the model name: jq -r '.model.display_name' <<<""$input""), and point statusLine to it: { ""type"": ""command"", ""command"": ""~/.claude/statusline.sh"" }. Show me the change to settings.json before writing it.

   Snippet:
   if jq -e '.rate_limits' <<<""$input"" >/dev/null 2>&1; then
     capture=~/.claude/token-usage.json
     line=$(jq -c --argjson now ""$(date +%s)"" '{captured_at: $now, rate_limits: .rate_limits}' <<<""$input"")
     percents='[.rate_limits.five_hour.used_percentage, .rate_limits.seven_day.used_percentage]'
     [ ""$(jq -c ""$percents"" <<<""$line"")"" != ""$(jq -c ""$percents"" ""$capture"" 2>/dev/null)"" ] \
       && printf '%s\n' ""$line"" >>~/.claude/token-usage-history.jsonl
     printf '%s\n' ""$line"" >""$capture.tmp"" && mv ""$capture.tmp"" ""$capture""
   fi

3. Check it without touching my real files: run the script twice with HOME set to a new empty temporary folder (create its .claude subfolder first), with this sample input, then once with ""used_percentage"":60 for five_hour:
   echo '{""model"":{""display_name"":""Test""},""rate_limits"":{""five_hour"":{""used_percentage"":12,""resets_at"":1800000000},""seven_day"":{""used_percentage"":34,""resets_at"":1800300000}}}' | HOME=<that folder> ~/.claude/statusline.sh
   <that folder>/.claude/token-usage.json must hold captured_at and the last rate_limits, and <that folder>/.claude/token-usage-history.jsonl exactly 2 lines (an unchanged capture is not appended). Show me both, then delete the folder. Rate limits are only reported for a Claude subscription (Pro or Max).

4. Tell me to open the tool from the Library menu of Pharo (Token budget) or with TokenConsumerPresenter open, and to check ""Fill from Claude Code"". The ""Session = week %"" field fills by itself once about 20 session percents have been used; until then it can be typed.
```

The capture is refreshed each time the status line is, and only for a Claude subscription: without one, Claude Code reports no rate limits and the typed values are used.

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
		'planTable',
		'file',
		'clock',
		'usageReader',
		'sessionShareInput',
		'summaryText'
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

{ #category : 'world menu' }
TokenConsumerPresenter class >> menuCommandOn: aBuilder [

	<worldMenu>
	(aBuilder item: 'Token budget')
		action: [ self open ];
		order: 45;
		parent: #Tools;
		help: 'Plan the weekly token budget of Claude day by day, filled from Claude Code.';
		iconName: #calendar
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
TokenConsumerPresenter >> adviceOf: aTokenConsumer at: aDateAndTime [
	"Answer the advice of aTokenConsumer, followed, when the session share is unknown, by how to give it."

	| advice |
	advice := aTokenConsumer adviceStringAt: aDateAndTime.
	aTokenConsumer sessionShare ifNotNil: [ ^ advice ].
	^ String streamContents: [ :stream |
		  stream
			  nextPutAll: advice;
			  cr;
			  cr;
			  nextPutAll:
				  'Type how much of the week a full session burns (Session = week %), or check Fill from Claude Code, to get hours of work and the last moment to work more.' ]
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
		 stream nextPut: $..
		 aProfile isSessionShareRough ifTrue: [
			 stream nextPutAll: ' The session share is a rough estimate (~): it gets precise as you use more of your sessions.' ] ])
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
					    add: nightStartInput width: (StandardFonts defaultFont widthOfString: '00:00') + 30;
					    add: 'for' expand: false;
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
				   add: 'Session = week %';
				   add: sessionShareInput;
				   nextRow;
				   add: autoFillCheckBox;
				   add: usageFileInput;
				   nextRow ])
		  height: 195;
		  add: usageLabel expand: false;
		  add: runButton expand: false;
		  add: summaryText height: StandardFonts defaultFont height * 8 + 24;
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
	summaryText := self newText
		               beNotEditable;
		               beWrapWord;
		               yourself.
	planTable := self newEasyColumnView.
	planTable
		addColumn: ((SpStringTableColumn title: 'Day' evaluated: [ :row | self dayString: row first ])
			 width: (StandardFonts defaultFont widthOfString: 'Wednesday 2026-12-30') + 30;
			 yourself);
		addColumn: (SpStringTableColumn title: 'Hours of work you should do' evaluated: [ :row | row third ifNil: [ '' ] ])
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
	sessionShareInput := self newTextInput placeholder: 'week % burnt by a full session, optional'.
	autoFillCheckBox := self newCheckBox label: 'Fill from Claude Code'.
	usageFileInput := self newTextInput.
	usageLabel := self newLabel
]

{ #category : 'initialization' }
TokenConsumerPresenter >> initializeWindow: aWindowPresenter [

	super initializeWindow: aWindowPresenter.
	aWindowPresenter
		title: 'Token budget';
		initialExtent: 660 @ 680
]

{ #category : 'accessing' }
TokenConsumerPresenter >> nightHoursInput [

	^ nightHoursInput
]

{ #category : 'accessing' }
TokenConsumerPresenter >> nightStartInput [

	^ nightStartInput
]

{ #category : 'private' }
TokenConsumerPresenter >> numberIn: aTextInput [
	"Answer the number typed in aTextInput, or nil when it is empty or not a number."

	| text |
	text := aTextInput text trimBoth.
	text ifEmpty: [ ^ nil ].
	^ Number readFrom: text ifFail: [ nil ]
]

{ #category : 'private' }
TokenConsumerPresenter >> percentString: aNumber [
	"Answer aNumber rounded to one decimal, without decimals when it is whole."

	| rounded |
	rounded := (aNumber * 10) rounded / 10.
	^ rounded isInteger
		  ifTrue: [ rounded printString ]
		  ifFalse: [ rounded printShowingDecimalPlaces: 1 ]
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
	"Answer one row per day: its date, the weekly percents to burn that day and the time of work that burns them at full session speed (nil when the session share is unknown, marked with ~ when it is rough)."

	| prefix |
	prefix := self model selected isSessionShareRough
		          ifTrue: [ '~' ]
		          ifFalse: [ '' ].
	^ (aTokenConsumer planFrom: aDateAndTime) collect: [ :day |
		  {
			  day key.
			  day value.
			  ((aTokenConsumer workStringFor: day value) ifNotNil: [ :work | prefix , work ]) } ]
]

{ #category : 'actions' }
TokenConsumerPresenter >> run [
	"Take the fields (and, when enabled, what Claude Code reported) into the selected profile, save the profiles, and show what to do: the verdict and today's work, then the work of each day until the weekly reset."

	| now profile consumer |
	now := clock value.
	profile := self model selected.
	self storeFieldsIn: profile at: now.
	profile autoFill ifTrue: [ self autoFill: profile ].
	self save.
	consumer := profile consumerAt: now.
	summaryText text: (self adviceOf: consumer at: now).
	planTable items: (self rowsOf: consumer from: now) asArray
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

	^ self numberIn: sessionInput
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

{ #category : 'accessing' }
TokenConsumerPresenter >> sessionShareInput [

	^ sessionShareInput
]

{ #category : 'private' }
TokenConsumerPresenter >> sessionShareStringOf: aProfile [
	"Answer the session share of aProfile as shown in its field: rounded, empty when unknown."

	^ aProfile sessionShare ifNil: [ '' ] ifNotNil: [ :percent | self percentString: percent ]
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
	sessionShareInput text: (self sessionShareStringOf: profile).
	autoFillCheckBox state: profile autoFill.
	usageFileInput text: profile usageFile
]

{ #category : 'private' }
TokenConsumerPresenter >> storeFieldsIn: aProfile at: aDateAndTime [
	"Store the fields in aProfile. The session share is only taken when it was changed, so that an estimated share keeps its precision and whether it is rough."

	aProfile
		weekResetsEvery: resetDayList selectedItem at: resetTimeInput text trimBoth;
		nightFrom: nightStartInput text trimBoth hours: nightHoursInput number;
		week: weekInput number;
		autoFill: autoFillCheckBox state;
		usageFile: usageFileInput text trimBoth;
		session: self sessionPercent resetAt: (self sessionResetAfter: aDateAndTime).
	sessionShareInput text trimBoth = (self sessionShareStringOf: aProfile) ifFalse: [
		aProfile sessionShare: (self numberIn: sessionShareInput) ]
]

{ #category : 'accessing' }
TokenConsumerPresenter >> summaryText [

	^ summaryText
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
