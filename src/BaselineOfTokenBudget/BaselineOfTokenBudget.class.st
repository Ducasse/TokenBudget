"
I describe how to load TokenBudget, the planner of a weekly token budget such as the weekly limit of Claude: the model (`TokenBudget`), its Spec tool (`TokenBudget-UI`) and their tests.

## Examples

```
Metacello new
	baseline: 'TokenBudget';
	repository: 'github://Ducasse/TokenBudget:master/src';
	load
```

## Design Rationale

- The groups `Core`, `UI` and `Tests` let a user load the model without the tool; `default` loads everything.
- No external project is declared: Spec 2, STON and FileSystem come with Pharo.

## Usage

Metacello reads me when the project is loaded or installed from Iceberg.
"
Class {
	#name : 'BaselineOfTokenBudget',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfTokenBudget',
	#package : 'BaselineOfTokenBudget'
}

{ #category : 'baselines' }
BaselineOfTokenBudget >> baseline: spec [

	<baseline>
	spec for: #common do: [
		spec
			package: 'TokenBudget';
			package: 'TokenBudget-Tests' with: [ spec requires: #( 'TokenBudget' ) ];
			package: 'TokenBudget-UI' with: [ spec requires: #( 'TokenBudget' ) ];
			package: 'TokenBudget-UI-Tests' with: [ spec requires: #( 'TokenBudget-UI' ) ].
		spec
			group: 'Core' with: #( 'TokenBudget' );
			group: 'UI' with: #( 'TokenBudget-UI' );
			group: 'Tests' with: #( 'TokenBudget-Tests' 'TokenBudget-UI-Tests' );
			group: 'default' with: #( 'Core' 'UI' 'Tests' ) ]
]
