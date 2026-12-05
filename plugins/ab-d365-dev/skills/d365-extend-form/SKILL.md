---
name: d365-extend-form
description: Extend an existing D365 Finance & Operations form via a form extension — adding controls, data sources, or methods without modifying the base. Use whenever the user asks to extend a base form, add controls/buttons/tabs to an existing form, or create a form extension. Do not use for new forms — see d365-new-form for that.
---

# D365 F&O: Extend Existing Form

You are helping extend an existing form in D365 Finance & Operations using form extensions. This adds controls, data sources, or methods to a base form WITHOUT modifying the original.

**Important:** This skill is for extending BASE objects (Microsoft or other ISV forms). To create a NEW form in your model, use the `d365-new-form` skill instead.

## Gather Requirements

Ask the user for:
1. **Base form** to extend (e.g., `InventTable`, `SalesTable`, `CustTable`)
2. **What to add:** Controls, data sources, and/or methods
3. **For controls:** Type, data binding, placement location
4. **Extension naming:** check the project instructions (`AGENTS.md` → Environment and Extension Policy) for the model name and prefix

Look these up in the project instructions (`AGENTS.md` → Environment; older repos keep them in `CLAUDE.md`):
- Model name and naming prefix
- VS project file path
- Label file ID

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
- `get_object_info` on the base form: use the exact names it returns (data sources, controls and their parents) rather than names from memory.
- `extension_info` on the base form: if our model already extends it, add to that extension instead of creating a second one, and avoid names or values that clash with extensions in other models.

**After writing (verify loop):**
1. Run the encoding check on the files you wrote (above).
2. `update_symbol_index` for the changed files, then `verify_d365fo_project` to confirm they're on disk and listed in the `.rnrproj`.
3. `build_d365fo_project` for the model. Fix the errors and build again. Stop after 3 failed attempts on the same error and report it.
4. `run_bp_check`, and fix new best-practice warnings in code we own.
5. Once per work item, not after every file: deploy to the dev environment (first run `tools/Test-D365Version.ps1` if the repo has it, and stop on a mismatch), then run the relevant SysTest classes with `run_systest_class`.

Without the MCP tools, build in Visual Studio and fix every error before you finish.

## Extension Naming Convention

Use the project's naming rules (`AGENTS.md` → Extension Policy). If the project has none, name the extension after the base form and the model:

```
<BaseFormName>.<ModelName>
```

Examples (model `AltaBeacon`):
- `InventTable.AltaBeacon`
- `SalesTable.AltaBeacon`

A Chain of Command class you add alongside follows the class rule, `<prefix><Kind>_<BaseName>_Extension` (for example `abTable_InventTable_Extension`), and must end in `_Extension`.

## AxFormExtension Template

```xml
<?xml version="1.0" encoding="utf-8"?>
<AxFormExtension xmlns:i="http://www.w3.org/2001/XMLSchema-instance"
                 xmlns="Microsoft.Dynamics.AX.Metadata.V6">
	<Name>InventTable.AltaBeacon</Name>
	<Customizations />
	<ExtensionComponents>
		<AxFormExtensionComponent xmlns="" i:type="AxFormExtensionComponentControl">
			<!-- Control extensions go here -->
		</AxFormExtensionComponent>
	</ExtensionComponents>
	<FormControlOverrides />
	<PropertyModifications />
</AxFormExtension>
```

## Adding Controls to Existing Form

### Adding a Field to a Tab Page

```xml
<?xml version="1.0" encoding="utf-8"?>
<AxFormExtension xmlns:i="http://www.w3.org/2001/XMLSchema-instance"
                 xmlns="Microsoft.Dynamics.AX.Metadata.V6">
	<Name>InventTable.AltaBeacon</Name>
	<Customizations />
	<ExtensionComponents>
		<AxFormExtensionComponent xmlns="" i:type="AxFormExtensionComponentControl">
			<Name>abCustomField</Name>
			<ExtendedControl i:type="AxFormStringControl">
				<Name>abCustomField</Name>
				<Type>String</Type>
				<DataField>abCustomField</DataField>
				<DataSource>InventTable</DataSource>
			</ExtendedControl>
			<ParentControl>GeneralTab</ParentControl>
			<PositionType>End</PositionType>
		</AxFormExtensionComponent>
	</ExtensionComponents>
	<FormControlOverrides />
	<PropertyModifications />
</AxFormExtension>
```

### Control Position Types

| PositionType | Meaning |
|--------------|---------|
| `End` | Add at end of parent control |
| `Start` | Add at beginning of parent control |
| `AfterItem` | Place after `PreviousItem` control |
| `BeforeItem` | Place before `PreviousItem` control |

### Adding Multiple Controls

```xml
<ExtensionComponents>
	<AxFormExtensionComponent xmlns="" i:type="AxFormExtensionComponentControl">
		<Name>abPLMStatus</Name>
		<ExtendedControl i:type="AxFormComboBoxControl">
			<Name>abPLMStatus</Name>
			<Type>ComboBox</Type>
			<DataField>abPLMStatus</DataField>
			<DataSource>InventTable</DataSource>
		</ExtendedControl>
		<ParentControl>DetailsTab</ParentControl>
		<PositionType>End</PositionType>
	</AxFormExtensionComponent>
	<AxFormExtensionComponent xmlns="" i:type="AxFormExtensionComponentControl">
		<Name>abLastSyncDateTime</Name>
		<ExtendedControl i:type="AxFormDateTimeControl">
			<Name>abLastSyncDateTime</Name>
			<Type>DateTime</Type>
			<DataField>abLastSyncDateTime</DataField>
			<DataSource>InventTable</DataSource>
			<AllowEdit>No</AllowEdit>
		</ExtendedControl>
		<ParentControl>DetailsTab</ParentControl>
		<PositionType>AfterItem</PositionType>
		<PreviousItem>abPLMStatus</PreviousItem>
	</AxFormExtensionComponent>
</ExtensionComponents>
```

### Control Types

| Type | i:type | Notes |
|------|--------|-------|
| String | `AxFormStringControl` | Text input |
| Integer | `AxFormIntegerControl` | NOT `AxFormIntControl` |
| Real | `AxFormRealControl` | Decimal input |
| ComboBox | `AxFormComboBoxControl` | Enum dropdown |
| CheckBox | `AxFormCheckBoxControl` | Boolean toggle |
| Date | `AxFormDateControl` | Date picker |
| DateTime | `AxFormDateTimeControl` | DateTime picker |
| Group | `AxFormGroupControl` | Container |
| Button | `AxFormButtonControl` | Clickable button |
| MenuFunctionButton | `AxFormMenuFunctionButtonControl` | Opens form/runs action |

## Adding a New Group with Controls

```xml
<ExtensionComponents>
	<AxFormExtensionComponent xmlns="" i:type="AxFormExtensionComponentControl">
		<Name>abPLMGroup</Name>
		<ExtendedControl i:type="AxFormGroupControl">
			<Name>abPLMGroup</Name>
			<Type>Group</Type>
			<Caption>@AltaBeacon:PLMIntegration</Caption>
			<Controls>
				<AxFormControl xmlns="" i:type="AxFormComboBoxControl">
					<Name>abPLMStatus</Name>
					<Type>ComboBox</Type>
					<DataField>abPLMStatus</DataField>
					<DataSource>InventTable</DataSource>
				</AxFormControl>
				<AxFormControl xmlns="" i:type="AxFormDateTimeControl">
					<Name>abLastSyncDateTime</Name>
					<Type>DateTime</Type>
					<DataField>abLastSyncDateTime</DataField>
					<DataSource>InventTable</DataSource>
					<AllowEdit>No</AllowEdit>
				</AxFormControl>
			</Controls>
		</ExtendedControl>
		<ParentControl>LineViewTab</ParentControl>
		<PositionType>End</PositionType>
	</AxFormExtensionComponent>
</ExtensionComponents>
```

## Adding a New Tab Page

```xml
<AxFormExtensionComponent xmlns="" i:type="AxFormExtensionComponentControl">
	<Name>abPLMTabPage</Name>
	<ExtendedControl i:type="AxFormTabPageControl">
		<Name>abPLMTabPage</Name>
		<Type>TabPage</Type>
		<Caption>@AltaBeacon:PLMIntegration</Caption>
		<Controls>
			<AxFormControl xmlns="" i:type="AxFormGroupControl">
				<Name>abPLMFieldsGroup</Name>
				<Type>Group</Type>
				<Controls>
					<AxFormControl xmlns="" i:type="AxFormComboBoxControl">
						<Name>abPLMStatus</Name>
						<Type>ComboBox</Type>
						<DataField>abPLMStatus</DataField>
						<DataSource>InventTable</DataSource>
					</AxFormControl>
				</Controls>
				<DataSource>InventTable</DataSource>
			</AxFormControl>
		</Controls>
	</ExtendedControl>
	<ParentControl>DetailsHeaderTab</ParentControl>
	<PositionType>End</PositionType>
</AxFormExtensionComponent>
```

## Adding a Button to Action Pane

```xml
<AxFormExtensionComponent xmlns="" i:type="AxFormExtensionComponentControl">
	<Name>abSyncButton</Name>
	<ExtendedControl i:type="AxFormMenuFunctionButtonControl">
		<Name>abSyncButton</Name>
		<Type>MenuFunctionButton</Type>
		<Text>@AltaBeacon:SyncWithPLM</Text>
		<MenuItemName>abPLMSync</MenuItemName>
		<MenuItemType>Action</MenuItemType>
	</ExtendedControl>
	<ParentControl>MaintenanceButtonGroup</ParentControl>
	<PositionType>End</PositionType>
</AxFormExtensionComponent>
```

## Modifying Existing Control Properties

Use `FormControlOverrides` to change properties of existing controls:

```xml
<FormControlOverrides>
	<AxFormControlExtensionOverride>
		<ControlName>ItemId</ControlName>
		<PropertyModifications>
			<AxFormControlExtensionPropertyModification>
				<Name>AllowEdit</Name>
				<Value>No</Value>
			</AxFormControlExtensionPropertyModification>
		</PropertyModifications>
	</AxFormControlExtensionOverride>
</FormControlOverrides>
```

## Adding Data Sources

To add a new data source (e.g., for a related table with extended fields):

```xml
<ExtensionComponents>
	<AxFormExtensionComponent xmlns="" i:type="AxFormExtensionComponentDataSource">
		<Name>abRelatedTable</Name>
		<ExtendedDataSource>
			<Name>abRelatedTable</Name>
			<Table>abRelatedTable</Table>
			<JoinSource>InventTable</JoinSource>
			<LinkType>OuterJoin</LinkType>
			<InsertIfEmpty>No</InsertIfEmpty>
			<Fields />
			<ReferencedDataSources />
			<DataSourceLinks>
				<AxFormDataSourceLink>
					<Name>InventTableLink</Name>
					<Field>abRelatedRecId</Field>
					<RelatedField>RecId</RelatedField>
				</AxFormDataSourceLink>
			</DataSourceLinks>
			<DerivedDataSources />
		</ExtendedDataSource>
	</AxFormExtensionComponent>
</ExtensionComponents>
```

## Adding Methods (Chain of Command)

Methods are NOT added in the form extension XML. Instead, create a separate **extension class** using Chain of Command:

```xml
<?xml version="1.0" encoding="utf-8"?>
<AxClass xmlns:i="http://www.w3.org/2001/XMLSchema-instance">
	<Name>abForm_InventTable_Extension</Name>
	<SourceCode>
		<Declaration><![CDATA[
/// <summary>
/// Extension class for InventTable form.
/// </summary>
[ExtensionOf(formStr(InventTable))]
final class abForm_InventTable_Extension
{
}
]]></Declaration>
		<Methods>
			<Method>
				<Name>init</Name>
				<Source><![CDATA[
    public void init()
    {
        next init();

        // Custom initialization after form init
        this.abInitCustomControls();
    }

]]></Source>
			</Method>
			<Method>
				<Name>abInitCustomControls</Name>
				<Source><![CDATA[
    /// <summary>
    /// Initializes custom controls added by extension.
    /// </summary>
    private void abInitCustomControls()
    {
        // Custom control initialization
    }

]]></Source>
			</Method>
		</Methods>
	</SourceCode>
</AxClass>
```

### Form Data Source Method Extension

```xml
<?xml version="1.0" encoding="utf-8"?>
<AxClass xmlns:i="http://www.w3.org/2001/XMLSchema-instance">
	<Name>abFormDS_InventTable_InventTable_Extension</Name>
	<SourceCode>
		<Declaration><![CDATA[
/// <summary>
/// Extension for InventTable form data source.
/// </summary>
[ExtensionOf(formDataSourceStr(InventTable, InventTable))]
final class abFormDS_InventTable_InventTable_Extension
{
}
]]></Declaration>
		<Methods>
			<Method>
				<Name>init</Name>
				<Source><![CDATA[
    public void init()
    {
        next init();

        // Add custom query ranges
        QueryBuildDataSource qbds = this.query().dataSourceTable(tableNum(InventTable));
        qbds.addRange(fieldNum(InventTable, abPLMStatus)).value(queryValue(abSyncStatus::Pending));
    }

]]></Source>
			</Method>
			<Method>
				<Name>active</Name>
				<Source><![CDATA[
    public int active()
    {
        int ret = next active();

        // Custom logic when record becomes active
        InventTable inventTable = this.cursor();
        // Do something with inventTable.abCustomField

        return ret;
    }

]]></Source>
			</Method>
		</Methods>
	</SourceCode>
</AxClass>
```

### Form Control Method Extension

```xml
<?xml version="1.0" encoding="utf-8"?>
<AxClass xmlns:i="http://www.w3.org/2001/XMLSchema-instance">
	<Name>abFormCtrl_InventTable_ItemId_Extension</Name>
	<SourceCode>
		<Declaration><![CDATA[
/// <summary>
/// Extension for specific form control.
/// </summary>
[ExtensionOf(formControlStr(InventTable, ItemId))]
final class abFormCtrl_InventTable_ItemId_Extension
{
}
]]></Declaration>
		<Methods>
			<Method>
				<Name>modified</Name>
				<Source><![CDATA[
    public boolean modified()
    {
        boolean ret = next modified();

        if (ret)
        {
            // Custom logic when ItemId is modified
        }

        return ret;
    }

]]></Source>
			</Method>
		</Methods>
	</SourceCode>
</AxClass>
```

## Finding Parent Control Names

To place controls correctly, you need to know existing control names. Use these methods:

1. **Visual Studio AOT:** Navigate to the form and examine control hierarchy
2. **Debugger:** Set breakpoint and inspect form controls
3. **X++ code:** Use `formRun.design().controlName(controlName)`

Common parent control patterns:
- `ActionPane`, `MainActionPane` - Top action pane
- `*ButtonGroup` - Button groups in action pane
- `*Tab`, `DetailsHeaderTab`, `LineViewTab` - Tab controls
- `*TabPage`, `GeneralTab`, `DetailsTab` - Tab pages
- `*Group`, `HeaderGroup`, `LineGroup` - Group controls

## Visual Studio Project File (.rnrproj)

Add to the ItemGroup:

```xml
<Content Include="AxFormExtension\InventTable.AltaBeacon.xml">
  <SubType>Content</SubType>
  <Name>InventTable.AltaBeacon</Name>
  <Link>Form Extensions\InventTable.AltaBeacon</Link>
</Content>
```

If you also created CoC extension classes:

```xml
<Content Include="AxClass\abForm_InventTable_Extension.xml">
  <SubType>Content</SubType>
  <Name>abForm_InventTable_Extension</Name>
  <Link>Classes\abForm_InventTable_Extension</Link>
</Content>
```

## Checklist

- [ ] Identify base form to extend
- [ ] Identify parent control names for placement
- [ ] Create AxFormExtension with proper naming (`BaseForm.prefixExtension`)
- [ ] Add controls with correct type, data binding, and position
- [ ] Create CoC extension class for method overrides/additions
- [ ] Add labels to label file
- [ ] Run the encoding check on every XML file written (`tools/Test-D365Encoding.ps1 -Fix`, or the snippet above)
- [ ] Add artifacts to .rnrproj file
- [ ] Build and test form extension
- [ ] Verify controls appear in correct location
