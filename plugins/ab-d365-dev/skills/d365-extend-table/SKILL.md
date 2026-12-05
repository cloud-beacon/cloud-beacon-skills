---
name: d365-extend-table
description: Extend an existing D365 Finance & Operations table via a table extension — adding fields, indexes, field groups, relations, or methods without modifying the base. Use whenever the user asks to extend a base table (e.g. SalesTable, InventTable, CustTable), add fields to an existing table, or create a table extension. Do not use for new tables — see d365-new-table for that.
---

# D365 F&O: Extend Existing Table

You are helping extend an existing table in D365 Finance & Operations using table extensions. This adds fields, indexes, field groups, relations, or methods to a base table WITHOUT modifying the original.

**Important:** This skill is for extending BASE objects (Microsoft or other ISV tables). To create a NEW table in your model, use the `d365-new-table` skill instead.

## Gather Requirements

Ask the user for:
1. **Base table** to extend (e.g., `InventTable`, `SalesTable`)
2. **What to add:** Fields, indexes, field groups, relations, and/or methods
3. **For fields:** Name, type, EDT, mandatory, etc.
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
- `get_object_info` on the base table: use the exact names it returns (fields, field groups, indexes, relations) rather than names from memory.
- `extension_info` on the base table: if our model already extends it, add to that extension instead of creating a second one, and avoid names or values that clash with extensions in other models.

**After writing (verify loop):**
1. Run the encoding check on the files you wrote (above).
2. `update_symbol_index` for the changed files, then `verify_d365fo_project` to confirm they're on disk and listed in the `.rnrproj`.
3. `build_d365fo_project` for the model. Fix the errors and build again. Stop after 3 failed attempts on the same error and report it.
4. `run_bp_check`, and fix new best-practice warnings in code we own.
5. Once per work item, not after every file: deploy to the dev environment (first run `tools/Test-D365Version.ps1` if the repo has it, and stop on a mismatch), then run the relevant SysTest classes with `run_systest_class`.

Without the MCP tools, build in Visual Studio and fix every error before you finish.

## Extension Naming Convention

Use the project's naming rules (`AGENTS.md` → Extension Policy). If the project has none, name the extension after the base table and the model:

```
<BaseTableName>.<ModelName>
```

Examples (model `AltaBeacon`):
- `InventTable.AltaBeacon`
- `SalesTable.AltaBeacon`

A Chain of Command class you add alongside follows the class rule, `<prefix><Kind>_<BaseName>_Extension` (for example `abTable_InventTable_Extension`), and must end in `_Extension`.

## AxTableExtension Template

```xml
<?xml version="1.0" encoding="utf-8"?>
<AxTableExtension xmlns:i="http://www.w3.org/2001/XMLSchema-instance">
	<Name>InventTable.AltaBeacon</Name>
	<FieldGroups />
	<Fields />
	<Indexes />
	<Mappings />
	<PropertyModifications />
	<Relations />
</AxTableExtension>
```

## Adding Fields

Add fields inside the `<Fields>` element:

```xml
<Fields>
	<AxTableField xmlns="" i:type="AxTableFieldString">
		<Name>abCustomField</Name>
		<ExtendedDataType>Description</ExtendedDataType>
		<Label>@LabelFile:abCustomFieldLabel</Label>
	</AxTableField>
	<AxTableField xmlns="" i:type="AxTableFieldEnum">
		<Name>abStatus</Name>
		<EnumType>abMyStatusEnum</EnumType>
		<Label>@LabelFile:abStatusLabel</Label>
	</AxTableField>
	<AxTableField xmlns="" i:type="AxTableFieldInt64">
		<Name>abRelatedRecId</Name>
		<ExtendedDataType>RefRecId</ExtendedDataType>
		<Label>@LabelFile:abRelatedRecIdLabel</Label>
	</AxTableField>
</Fields>
```

### Field Types

| Type | i:type | Key Property |
|------|--------|--------------|
| String | `AxTableFieldString` | `ExtendedDataType` |
| Integer | `AxTableFieldInt` | `ExtendedDataType` |
| Real | `AxTableFieldReal` | `ExtendedDataType` |
| Int64 | `AxTableFieldInt64` | `ExtendedDataType` |
| Enum | `AxTableFieldEnum` | `EnumType` |
| Date | `AxTableFieldDate` | `ExtendedDataType` |
| DateTime | `AxTableFieldUtcDateTime` | `ExtendedDataType` |
| Guid | `AxTableFieldGuid` | `ExtendedDataType` |
| Container | `AxTableFieldContainer` | — |

**Critical:** Field elements require `xmlns=""` alongside the `i:type` attribute.

## Adding Field Groups

Extend or create field groups:

```xml
<FieldGroups>
	<AxTableFieldGroup>
		<Name>abCustomGroup</Name>
		<Label>@LabelFile:abCustomGroupLabel</Label>
		<Fields>
			<AxTableFieldGroupField>
				<DataField>abCustomField</DataField>
			</AxTableFieldGroupField>
			<AxTableFieldGroupField>
				<DataField>abStatus</DataField>
			</AxTableFieldGroupField>
		</Fields>
	</AxTableFieldGroup>
</FieldGroups>
```

### Adding Fields to Existing Field Groups

To add your fields to an existing field group (like `AutoLookup`), you need to use field group extensions:

```xml
<FieldGroups>
	<AxTableFieldGroup>
		<Name>AutoLookup</Name>
		<Fields>
			<AxTableFieldGroupField>
				<DataField>abCustomField</DataField>
			</AxTableFieldGroupField>
		</Fields>
	</AxTableFieldGroup>
</FieldGroups>
```

## Adding Indexes

```xml
<Indexes>
	<AxTableIndex>
		<Name>abCustomIdx</Name>
		<AllowDuplicates>No</AllowDuplicates>
		<Fields>
			<AxTableIndexField>
				<DataField>abCustomField</DataField>
			</AxTableIndexField>
		</Fields>
	</AxTableIndex>
</Indexes>
```

## Adding Relations

```xml
<Relations>
	<AxTableRelation>
		<Name>abRelatedTable</Name>
		<RelatedTable>abRelatedTable</RelatedTable>
		<Constraints>
			<AxTableRelationConstraint xmlns="" i:type="AxTableRelationConstraintField">
				<Name>RecIdConstraint</Name>
				<Field>abRelatedRecId</Field>
				<RelatedField>RecId</RelatedField>
			</AxTableRelationConstraint>
		</Constraints>
	</AxTableRelation>
</Relations>
```

## Adding Methods (Chain of Command)

Methods are NOT added in the table extension XML. Instead, create a separate **extension class** using Chain of Command:

```xml
<?xml version="1.0" encoding="utf-8"?>
<AxClass xmlns:i="http://www.w3.org/2001/XMLSchema-instance">
	<Name>abTable_InventTable_Extension</Name>
	<SourceCode>
		<Declaration><![CDATA[
/// <summary>
/// Extension class for InventTable.
/// </summary>
[ExtensionOf(tableStr(InventTable))]
final class abTable_InventTable_Extension
{
}
]]></Declaration>
		<Methods>
			<Method>
				<Name>validateWrite</Name>
				<Source><![CDATA[
    public boolean validateWrite()
    {
        boolean ret = next validateWrite();

        if (ret)
        {
            // Custom validation
            if (!this.abCustomField)
            {
                ret = checkFailed("@LabelFile:abCustomFieldRequired");
            }
        }

        return ret;
    }

]]></Source>
			</Method>
			<Method>
				<Name>abCustomMethod</Name>
				<Source><![CDATA[
    /// <summary>
    /// Custom method added to the table.
    /// </summary>
    /// <returns>Calculated value.</returns>
    public str abCustomMethod()
    {
        return strFmt("%1 - %2", this.ItemId, this.abCustomField);
    }

]]></Source>
			</Method>
		</Methods>
	</SourceCode>
</AxClass>
```

**Key points:**
- Use `[ExtensionOf(tableStr(TableName))]` attribute
- Class must be `final`
- Use `next` keyword to call base implementation
- New methods can be added directly (no `next` needed)
- Access table fields via `this.FieldName`

## Complete Table Extension Example

```xml
<?xml version="1.0" encoding="utf-8"?>
<AxTableExtension xmlns:i="http://www.w3.org/2001/XMLSchema-instance">
	<Name>InventTable.AltaBeacon</Name>
	<FieldGroups>
		<AxTableFieldGroup>
			<Name>abPLMGroup</Name>
			<Label>@AltaBeacon:PLMFields</Label>
			<Fields>
				<AxTableFieldGroupField>
					<DataField>abPLMStatus</DataField>
				</AxTableFieldGroupField>
				<AxTableFieldGroupField>
					<DataField>abLastSyncDateTime</DataField>
				</AxTableFieldGroupField>
			</Fields>
		</AxTableFieldGroup>
	</FieldGroups>
	<Fields>
		<AxTableField xmlns="" i:type="AxTableFieldEnum">
			<Name>abPLMStatus</Name>
			<EnumType>abSyncStatus</EnumType>
			<Label>@AltaBeacon:PLMStatus</Label>
		</AxTableField>
		<AxTableField xmlns="" i:type="AxTableFieldUtcDateTime">
			<Name>abLastSyncDateTime</Name>
			<ExtendedDataType>TransDateTime</ExtendedDataType>
			<Label>@AltaBeacon:LastSyncDateTime</Label>
		</AxTableField>
	</Fields>
	<Indexes>
		<AxTableIndex>
			<Name>abPLMStatusIdx</Name>
			<AllowDuplicates>Yes</AllowDuplicates>
			<Fields>
				<AxTableIndexField>
					<DataField>abPLMStatus</DataField>
				</AxTableIndexField>
			</Fields>
		</AxTableIndex>
	</Indexes>
	<Mappings />
	<PropertyModifications />
	<Relations />
</AxTableExtension>
```

## Visual Studio Project File (.rnrproj)

Add to the ItemGroup:

```xml
<Content Include="AxTableExtension\InventTable.AltaBeacon.xml">
  <SubType>Content</SubType>
  <Name>InventTable.AltaBeacon</Name>
  <Link>Table Extensions\InventTable.AltaBeacon</Link>
</Content>
```

If you also created a CoC extension class:

```xml
<Content Include="AxClass\abTable_InventTable_Extension.xml">
  <SubType>Content</SubType>
  <Name>abTable_InventTable_Extension</Name>
  <Link>Classes\abTable_InventTable_Extension</Link>
</Content>
```

## Accessing Extended Fields in X++

```xpp
// Extended fields are accessed like regular fields
InventTable inventTable;
select firstonly inventTable where inventTable.ItemId == "ITEM001";

// Access extension field
abSyncStatus status = inventTable.abPLMStatus;

// Update extension field
ttsbegin;
inventTable.selectForUpdate(true);
inventTable.abPLMStatus = abSyncStatus::Complete;
inventTable.abLastSyncDateTime = DateTimeUtil::utcNow();
inventTable.update();
ttscommit;
```

## Checklist

- [ ] Identify base table to extend
- [ ] Create AxTableExtension with proper naming (`BaseTable.prefixExtension`)
- [ ] Add fields with `xmlns=""` and correct `i:type`
- [ ] Add field groups for UI organization
- [ ] Add indexes for query performance
- [ ] Create CoC extension class for method overrides/additions
- [ ] Add labels to label file
- [ ] Run the encoding check on every XML file written (`tools/Test-D365Encoding.ps1 -Fix`, or the snippet above)
- [ ] Add artifacts to .rnrproj file
- [ ] Build and sync database
- [ ] Verify fields appear on table in AOT
