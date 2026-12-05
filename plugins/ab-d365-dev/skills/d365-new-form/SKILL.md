---
name: d365-new-form
description: Create a new D365 Finance & Operations form using standard patterns (SimpleList, SimpleListDetails, DetailsFormMaster, Custom). Use whenever the user asks to create, add, or scaffold a new form for displaying or editing D365 / X++ data, including selecting a form pattern and wiring up data sources.
---

# D365 F&O: Create Form

You are helping create a form in D365 Finance & Operations for displaying and editing data.

## Gather Requirements

Ask the user for:
1. **Form name** (e.g., `MyTableForm`)
2. **Data source table(s)** to display
3. **Form pattern** (SimpleList, SimpleListDetails, DetailsFormMaster, Custom)
4. **Key fields** to show in grid/header
5. **Label file ID** to use
6. **Visual Studio project file path** (.rnrproj)

## Critical: File Encoding

**All D365 XML files MUST be UTF-8 without a BOM, with CRLF line endings.** Many agent file-writing tools write LF, and Visual Studio and the D365 tooling can't read LF-only metadata. After writing or editing XML files:

- If the repo has `tools/Test-D365Encoding.ps1`, run it on the files you wrote: `powershell -ExecutionPolicy Bypass -File tools/Test-D365Encoding.ps1 -Fix -Path <file or folder>`.
- Otherwise normalize each file:

```powershell
$content = [System.IO.File]::ReadAllText($filePath)
$content = $content.Replace("`r`n", "`n").Replace("`n", "`r`n")
[System.IO.File]::WriteAllText($filePath, $content, [System.Text.UTF8Encoding]::new($false))
```

## Ground and verify (d365fo MCP tools)

If the d365fo MCP tools are available in this session, use them as below. If they aren't, search the Microsoft metadata folder and the repo's `Metadata/` folder instead (the project instructions, `AGENTS.md` → Environment, give the paths). Either way, this skill writes the metadata files: don't use the MCP server's `generate_object` or `d365fo_file` tools for that.

**Before writing:**
- `search` for the name you plan to use, to confirm nothing by that name exists yet, and `validate_object_naming` to check it against the project's prefix and naming rules.
- `labels` search for each caption or help text before creating a label. Reuse an existing label from the project's label file when one fits.
- `get_object_info` on each standard table, view or form you build on, to use its exact field and data source names.

**After writing (verify loop):**
1. Run the encoding check on the files you wrote (above).
2. `update_symbol_index` for the changed files, then `verify_d365fo_project` to confirm they're on disk and listed in the `.rnrproj`.
3. `build_d365fo_project` for the model. Fix the errors and build again. Stop after 3 failed attempts on the same error and report it.
4. `run_bp_check`, and fix new best-practice warnings in code we own.
5. Once per work item, not after every file: deploy to the dev environment (first run `tools/Test-D365Version.ps1` if the repo has it, and stop on a mismatch), then run the relevant SysTest classes with `run_systest_class`.

Without the MCP tools, build in Visual Studio and fix every error before you finish.

## Form Patterns Overview

| Pattern | Use Case | Structure |
|---------|----------|-----------|
| `SimpleList` | Basic list without details | Action pane → Filter → Grid |
| `SimpleListDetails` | List with detail pane | Action pane → Filter → Grid + Details |
| `DetailsFormMaster` | Full master data form | Action pane → Header → Tabs with fields |
| `ListPage` | Navigation list pages | Action pane → Filter → Grid (read-only navigation) |
| `Custom` | Non-standard layouts | Flexible structure |

## SimpleList Template

```xml
<?xml version="1.0" encoding="utf-8"?>
<AxForm xmlns:i="http://www.w3.org/2001/XMLSchema-instance"
        xmlns="Microsoft.Dynamics.AX.Metadata.V6">
	<Name>MyTableForm</Name>
	<SourceCode>
		<Methods xmlns="">
			<Method>
				<Name>classDeclaration</Name>
				<Source><![CDATA[
[Form]
public class MyTableForm extends FormRun
{
}
]]></Source>
			</Method>
		</Methods>
		<DataSources xmlns="" />
		<DataControls xmlns="" />
		<Members xmlns="" />
	</SourceCode>
	<DataSources>
		<AxFormDataSource xmlns="">
			<Name>MyTable</Name>
			<Table>MyTable</Table>
			<InsertIfEmpty>No</InsertIfEmpty>
			<Fields />
			<ReferencedDataSources />
			<DataSourceLinks />
			<DerivedDataSources />
		</AxFormDataSource>
	</DataSources>
	<Design>
		<Caption xmlns="">@LabelFile:MyTableFormCaption</Caption>
		<Pattern xmlns="">SimpleList</Pattern>
		<PatternVersion xmlns="">1.1</PatternVersion>
		<Style xmlns="">SimpleList</Style>
		<Controls xmlns="">
			<AxFormControl xmlns="" i:type="AxFormActionPaneControl">
				<Name>MainActionPane</Name>
				<Type>ActionPane</Type>
				<FormControlExtension>
					<Name>MainActionPane</Name>
					<ExtensionComponents />
				</FormControlExtension>
				<Controls>
					<AxFormControl xmlns="" i:type="AxFormButtonGroupControl">
						<Name>NewDeleteGroup</Name>
						<Type>ButtonGroup</Type>
						<Controls>
							<AxFormControl xmlns="" i:type="AxFormCommandButtonControl">
								<Name>NewButton</Name>
								<Type>CommandButton</Type>
								<Command>New</Command>
							</AxFormControl>
							<AxFormControl xmlns="" i:type="AxFormCommandButtonControl">
								<Name>DeleteButton</Name>
								<Type>CommandButton</Type>
								<Command>DeleteRecord</Command>
							</AxFormControl>
						</Controls>
					</AxFormControl>
				</Controls>
			</AxFormControl>
			<AxFormControl xmlns="" i:type="AxFormGroupControl">
				<Name>FilterGroup</Name>
				<Pattern>CustomAndQuickFilters</Pattern>
				<PatternVersion>1.1</PatternVersion>
				<Type>Group</Type>
				<Controls>
					<AxFormControl xmlns="" i:type="AxFormControlExtensionHost">
						<Name>QuickFilterControl</Name>
						<FormControlExtension>
							<Name>QuickFilterControl</Name>
							<ExtensionComponents>
								<AxFormControlExtensionComponent i:type="AxFormControlQuickFilterExtension">
									<Name>QuickFilter</Name>
									<TargetControl>MainGrid</TargetControl>
								</AxFormControlExtensionComponent>
							</ExtensionComponents>
						</FormControlExtension>
					</AxFormControl>
				</Controls>
			</AxFormControl>
			<AxFormControl xmlns="" i:type="AxFormGridControl">
				<Name>MainGrid</Name>
				<Type>Grid</Type>
				<Controls>
					<!-- Grid columns go here -->
				</Controls>
				<DataSource>MyTable</DataSource>
			</AxFormControl>
		</Controls>
	</Design>
</AxForm>
```

## SimpleListDetails Template

```xml
<?xml version="1.0" encoding="utf-8"?>
<AxForm xmlns:i="http://www.w3.org/2001/XMLSchema-instance"
        xmlns="Microsoft.Dynamics.AX.Metadata.V6">
	<Name>MyTableDetailsForm</Name>
	<SourceCode>
		<Methods xmlns="">
			<Method>
				<Name>classDeclaration</Name>
				<Source><![CDATA[
[Form]
public class MyTableDetailsForm extends FormRun
{
}
]]></Source>
			</Method>
		</Methods>
		<DataSources xmlns="" />
		<DataControls xmlns="" />
		<Members xmlns="" />
	</SourceCode>
	<DataSources>
		<AxFormDataSource xmlns="">
			<Name>MyTable</Name>
			<Table>MyTable</Table>
			<InsertIfEmpty>No</InsertIfEmpty>
			<Fields />
			<ReferencedDataSources />
			<DataSourceLinks />
			<DerivedDataSources />
		</AxFormDataSource>
	</DataSources>
	<Design>
		<Caption xmlns="">@LabelFile:MyTableFormCaption</Caption>
		<Pattern xmlns="">SimpleListDetails</Pattern>
		<PatternVersion xmlns="">1.1</PatternVersion>
		<Style xmlns="">SimpleListDetails</Style>
		<Controls xmlns="">
			<AxFormControl xmlns="" i:type="AxFormActionPaneControl">
				<Name>MainActionPane</Name>
				<Type>ActionPane</Type>
				<FormControlExtension>
					<Name>MainActionPane</Name>
					<ExtensionComponents />
				</FormControlExtension>
				<Controls />
			</AxFormControl>
			<AxFormControl xmlns="" i:type="AxFormGroupControl">
				<Name>NavigationList</Name>
				<Type>Group</Type>
				<Controls>
					<AxFormControl xmlns="" i:type="AxFormGroupControl">
						<Name>FilterGroup</Name>
						<Pattern>CustomAndQuickFilters</Pattern>
						<PatternVersion>1.1</PatternVersion>
						<Type>Group</Type>
						<Controls>
							<AxFormControl xmlns="" i:type="AxFormControlExtensionHost">
								<Name>QuickFilterControl</Name>
								<FormControlExtension>
									<Name>QuickFilterControl</Name>
									<ExtensionComponents>
										<AxFormControlExtensionComponent i:type="AxFormControlQuickFilterExtension">
											<Name>QuickFilter</Name>
											<TargetControl>MainGrid</TargetControl>
										</AxFormControlExtensionComponent>
									</ExtensionComponents>
								</FormControlExtension>
							</AxFormControl>
						</Controls>
					</AxFormControl>
					<AxFormControl xmlns="" i:type="AxFormGridControl">
						<Name>MainGrid</Name>
						<Type>Grid</Type>
						<Controls>
							<!-- Grid columns -->
						</Controls>
						<DataSource>MyTable</DataSource>
					</AxFormControl>
				</Controls>
			</AxFormControl>
			<AxFormControl xmlns="" i:type="AxFormGroupControl">
				<Name>DetailsPanel</Name>
				<Type>Group</Type>
				<Controls>
					<AxFormControl xmlns="" i:type="AxFormGroupControl">
						<Name>DetailsHeader</Name>
						<Type>Group</Type>
						<Controls>
							<!-- Key fields shown at top of details -->
						</Controls>
						<DataSource>MyTable</DataSource>
					</AxFormControl>
					<AxFormControl xmlns="" i:type="AxFormTabControl">
						<Name>DetailsTabs</Name>
						<Type>Tab</Type>
						<Controls>
							<AxFormControl xmlns="" i:type="AxFormTabPageControl">
								<Name>GeneralTab</Name>
								<Type>TabPage</Type>
								<Caption>@SYS2952</Caption>
								<Controls>
									<!-- Detail fields -->
								</Controls>
								<DataSource>MyTable</DataSource>
							</AxFormControl>
						</Controls>
					</AxFormControl>
				</Controls>
			</AxFormControl>
		</Controls>
	</Design>
</AxForm>
```

## Form Control Types

### String Field
```xml
<AxFormControl xmlns="" i:type="AxFormStringControl">
	<Name>MyTable_Name</Name>
	<Type>String</Type>
	<DataField>Name</DataField>
	<DataSource>MyTable</DataSource>
</AxFormControl>
```

### Integer Field
**IMPORTANT:** Use `AxFormIntegerControl` (NOT `AxFormIntControl` - that's invalid)
```xml
<AxFormControl xmlns="" i:type="AxFormIntegerControl">
	<Name>MyTable_Quantity</Name>
	<Type>Integer</Type>
	<DataField>Quantity</DataField>
	<DataSource>MyTable</DataSource>
</AxFormControl>
```

### Real (Decimal) Field
```xml
<AxFormControl xmlns="" i:type="AxFormRealControl">
	<Name>MyTable_Amount</Name>
	<Type>Real</Type>
	<DataField>Amount</DataField>
	<DataSource>MyTable</DataSource>
</AxFormControl>
```

### Enum (ComboBox) Field
```xml
<AxFormControl xmlns="" i:type="AxFormComboBoxControl">
	<Name>MyTable_Status</Name>
	<Type>ComboBox</Type>
	<DataField>Status</DataField>
	<DataSource>MyTable</DataSource>
</AxFormControl>
```

### Date Field
```xml
<AxFormControl xmlns="" i:type="AxFormDateControl">
	<Name>MyTable_TransDate</Name>
	<Type>Date</Type>
	<DataField>TransDate</DataField>
	<DataSource>MyTable</DataSource>
</AxFormControl>
```

### DateTime Field
```xml
<AxFormControl xmlns="" i:type="AxFormDateTimeControl">
	<Name>MyTable_CreatedDateTime</Name>
	<Type>DateTime</Type>
	<DataField>CreatedDateTime</DataField>
	<DataSource>MyTable</DataSource>
</AxFormControl>
```

### CheckBox Field
```xml
<AxFormControl xmlns="" i:type="AxFormCheckBoxControl">
	<Name>MyTable_IsActive</Name>
	<Type>CheckBox</Type>
	<DataField>IsActive</DataField>
	<DataSource>MyTable</DataSource>
</AxFormControl>
```

## Action Pane with Menu Function Button

To add a button that opens another form or runs an action:

```xml
<AxFormControl xmlns="" i:type="AxFormActionPaneControl">
	<Name>MainActionPane</Name>
	<Type>ActionPane</Type>
	<FormControlExtension>
		<Name>MainActionPane</Name>
		<ExtensionComponents />
	</FormControlExtension>
	<Controls>
		<AxFormControl xmlns="" i:type="AxFormButtonGroupControl">
			<Name>ActionGroup</Name>
			<Type>ButtonGroup</Type>
			<Controls>
				<AxFormControl xmlns="" i:type="AxFormMenuFunctionButtonControl">
					<Name>OpenRelatedForm</Name>
					<Type>MenuFunctionButton</Type>
					<Text>@LabelFile:OpenRelatedLabel</Text>
					<MenuItemName>RelatedForm</MenuItemName>
					<MenuItemType>Display</MenuItemType>
				</AxFormControl>
				<AxFormControl xmlns="" i:type="AxFormMenuFunctionButtonControl">
					<Name>RunProcess</Name>
					<Type>MenuFunctionButton</Type>
					<Text>@LabelFile:RunProcessLabel</Text>
					<MenuItemName>MyProcess</MenuItemName>
					<MenuItemType>Action</MenuItemType>
				</AxFormControl>
			</Controls>
		</AxFormControl>
	</Controls>
</AxFormControl>
```

## Form Methods (X++ Code-Behind)

### Override init()
```xml
<Method>
	<Name>init</Name>
	<Source><![CDATA[
    public void init()
    {
        super();
        // Initialization logic
    }

]]></Source>
</Method>
```

### Override run()
```xml
<Method>
	<Name>run</Name>
	<Source><![CDATA[
    public void run()
    {
        super();
        // After form loads
    }

]]></Source>
</Method>
```

### Data Source Methods

Add to `<DataSources xmlns="" />` in SourceCode:
```xml
<DataSources xmlns="">
	<DataSource>
		<Name>MyTable</Name>
		<Methods>
			<Method>
				<Name>init</Name>
				<Source><![CDATA[
    public void init()
    {
        super();
        // Data source initialization
    }

]]></Source>
			</Method>
			<Method>
				<Name>executeQuery</Name>
				<Source><![CDATA[
    public void executeQuery()
    {
        // Modify query before execution
        super();
    }

]]></Source>
			</Method>
		</Methods>
	</DataSource>
</DataSources>
```

## Visual Studio Project File (.rnrproj)

Add to the ItemGroup:

```xml
<Content Include="AxForm\MyTableForm.xml">
  <SubType>Content</SubType>
  <Name>MyTableForm</Name>
  <Link>Forms\MyTableForm</Link>
</Content>
```

## Labels

Add to your label file:

```
MyTableFormCaption=My Table
 ;Form caption
OpenRelatedLabel=Open related
 ;Button label
RunProcessLabel=Run process
 ;Button label
```

## Common Gotchas

### Control Type Errors
- **Integer:** Use `AxFormIntegerControl` (NOT `AxFormIntControl`)
- **All controls need** `xmlns=""` when using `i:type`

### Pattern Compliance
- Each pattern expects specific control hierarchy
- Missing required controls cause pattern validation warnings
- Check pattern documentation in Visual Studio

### Data Source Issues
- `InsertIfEmpty="No"` prevents phantom empty records
- Link child data sources properly with `DataSourceLinks`

## Checklist

- [ ] Create AxForm with appropriate pattern
- [ ] Add data source(s) linked to table(s)
- [ ] Add action pane with common buttons (New, Delete, etc.)
- [ ] Add filter group with quick filter
- [ ] Add grid with bound columns
- [ ] Add detail fields/tabs (if SimpleListDetails or DetailsFormMaster)
- [ ] Create AxMenuItemDisplay pointing to form
- [ ] Add labels to label file
- [ ] Run the encoding check on every XML file written (`tools/Test-D365Encoding.ps1 -Fix`, or the snippet above)
- [ ] Add artifacts to .rnrproj file
- [ ] Build and test form behavior
