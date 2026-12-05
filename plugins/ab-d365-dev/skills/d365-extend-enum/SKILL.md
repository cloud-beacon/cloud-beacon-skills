---
name: d365-extend-enum
description: Extend an existing D365 Finance & Operations enum by adding new values, when the base enum is IsExtensible. Use whenever the user asks to extend a base enum, add new values to an existing enum (e.g. SalesStatus, InventTransType), or create an enum extension. Do not use for new enums — see d365-new-enum for that.
---

# D365 F&O: Extend Existing Enum

You are helping extend an existing enumeration in D365 Finance & Operations using enum extensions. This adds new values to a base enum WITHOUT modifying the original.

**Important:** This skill is for extending BASE objects (Microsoft or other ISV enums). To create a NEW enum in your model, use the `d365-new-enum` skill instead.

**Prerequisite:** The base enum must have `IsExtensible = true`. Standard Microsoft enums are typically extensible, but some are not.

## Gather Requirements

Ask the user for:
1. **Base enum** to extend (e.g., `SalesStatus`, `InventTransType`)
2. **New values** to add (name, label, integer value)
3. **Extension naming:** check the project instructions (`AGENTS.md` → Environment and Extension Policy) for the model name and prefix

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
- `get_object_info` on the base enum: use the exact names it returns and values, and check that `IsExtensible` is true rather than names from memory.
- `extension_info` on the base enum: if our model already extends it, add to that extension instead of creating a second one, and avoid names or values that clash with extensions in other models.

**After writing (verify loop):**
1. Run the encoding check on the files you wrote (above).
2. `update_symbol_index` for the changed files, then `verify_d365fo_project` to confirm they're on disk and listed in the `.rnrproj`.
3. `build_d365fo_project` for the model. Fix the errors and build again. Stop after 3 failed attempts on the same error and report it.
4. `run_bp_check`, and fix new best-practice warnings in code we own.
5. Once per work item, not after every file: deploy to the dev environment (first run `tools/Test-D365Version.ps1` if the repo has it, and stop on a mismatch), then run the relevant SysTest classes with `run_systest_class`.

Without the MCP tools, build in Visual Studio and fix every error before you finish.

## Extension Naming Convention

Use the project's naming rules (`AGENTS.md` → Extension Policy). If the project has none, name the extension after the base enum and the model:

```
<BaseEnumName>.<ModelName>
```

Examples (model `AltaBeacon`):
- `SalesStatus.AltaBeacon`
- `InventTransType.AltaBeacon`

A Chain of Command class you add alongside follows the class rule, `<prefix><Kind>_<BaseName>_Extension` (for example `abTable_InventTable_Extension`), and must end in `_Extension`.

## AxEnumExtension Template

```xml
<?xml version="1.0" encoding="utf-8"?>
<AxEnumExtension xmlns:i="http://www.w3.org/2001/XMLSchema-instance">
	<Name>SalesStatus.AltaBeacon</Name>
	<EnumValues>
		<AxEnumValue>
			<Name>abPLMPending</Name>
			<Label>@AltaBeacon:PLMPending</Label>
			<Value>100</Value>
		</AxEnumValue>
		<AxEnumValue>
			<Name>abPLMSynced</Name>
			<Label>@AltaBeacon:PLMSynced</Label>
			<Value>101</Value>
		</AxEnumValue>
	</EnumValues>
</AxEnumExtension>
```

## Key Rules for Enum Extensions

### Value Selection

1. **Use high values** (100+) to avoid conflicts with base enum values
2. **Leave gaps** between your values for future additions
3. **Values must be unique** across base enum + all extensions
4. **Document your value ranges** in the project instructions (`AGENTS.md`) or code comments

Recommended value ranges:
```
Base enum:      0-49
Future base:    50-99
Extension 1:    100-149
Extension 2:    150-199
Extension 3:    200-249
```

### Checking If Enum Is Extensible

Before extending, verify the enum allows extensions:

1. **In Visual Studio AOT:** Check `IsExtensible` property on the enum
2. **In X++:** `DictEnum::isExtensible(enumNum(EnumName))`

If the enum is NOT extensible, you cannot add values. Consider:
- Creating a new enum in your model
- Using a different approach (lookup table, configuration)
- Requesting Microsoft make it extensible (via Ideas portal)

## Adding Multiple Values

```xml
<EnumValues>
	<AxEnumValue>
		<Name>abStatusA</Name>
		<Label>@AltaBeacon:StatusALabel</Label>
		<Value>100</Value>
	</AxEnumValue>
	<AxEnumValue>
		<Name>abStatusB</Name>
		<Label>@AltaBeacon:StatusBLabel</Label>
		<Value>101</Value>
	</AxEnumValue>
	<AxEnumValue>
		<Name>abStatusC</Name>
		<Label>@AltaBeacon:StatusCLabel</Label>
		<Value>102</Value>
	</AxEnumValue>
</EnumValues>
```

## Using Extended Enum Values in X++

```xpp
// Reference extended enum value like any other
SalesTable salesTable;
salesTable.SalesStatus = SalesStatus::abPLMPending;

// In switch statements
switch (salesTable.SalesStatus)
{
    case SalesStatus::None:
        // Handle None
        break;
    case SalesStatus::Backorder:
        // Handle Backorder
        break;
    case SalesStatus::abPLMPending:
        // Handle custom value
        this.abHandlePLMPending();
        break;
    case SalesStatus::abPLMSynced:
        // Handle custom value
        this.abHandlePLMSynced();
        break;
}

// In if statements
if (salesTable.SalesStatus == SalesStatus::abPLMPending)
{
    // Handle PLM pending
}
```

## Handling Extended Values in Base Code

Since base code doesn't know about your extended values, you may need to handle them via Chain of Command:

```xml
<?xml version="1.0" encoding="utf-8"?>
<AxClass xmlns:i="http://www.w3.org/2001/XMLSchema-instance">
	<Name>abClass_SalesTableType_Extension</Name>
	<SourceCode>
		<Declaration><![CDATA[
/// <summary>
/// Extension to handle custom SalesStatus values.
/// </summary>
[ExtensionOf(classStr(SalesTableType))]
final class abClass_SalesTableType_Extension
{
}
]]></Declaration>
		<Methods>
			<Method>
				<Name>canInvoiceBeUpdated</Name>
				<Source><![CDATA[
    protected boolean canInvoiceBeUpdated()
    {
        SalesTable salesTable = this.salesTable();

        // Handle custom status values
        if (salesTable.SalesStatus == SalesStatus::abPLMPending)
        {
            return false; // Block invoice while PLM sync pending
        }

        return next canInvoiceBeUpdated();
    }

]]></Source>
			</Method>
		</Methods>
	</SourceCode>
</AxClass>
```

## Common Enums to Extend

| Enum | Purpose | Typical Extensions |
|------|---------|-------------------|
| `ModuleInventPurchSales` | Module context | Custom module types |
| `ItemType` | Product types | Custom product classifications |
| `SalesStatus` | Sales order status | Custom workflow states |
| `PurchStatus` | Purchase order status | Custom workflow states |
| `InventTransType` | Inventory transaction types | Custom transaction types |
| `WHSWorkType` | Warehouse work types | Custom work operations |

## Visual Studio Project File (.rnrproj)

Add to the ItemGroup:

```xml
<Content Include="AxEnumExtension\SalesStatus.AltaBeacon.xml">
  <SubType>Content</SubType>
  <Name>SalesStatus.AltaBeacon</Name>
  <Link>Enum Extensions\SalesStatus.AltaBeacon</Link>
</Content>
```

## Labels

Add to your label file:

```
PLMPending=PLM Sync Pending
 ;Extended enum value label
PLMSynced=PLM Synced
 ;Extended enum value label
```

## Debugging Enum Extension Issues

### Value Conflicts

If you get errors about duplicate values:
1. Check all extensions of the same enum
2. Verify your values don't overlap with base or other extensions
3. Use `DictEnum` to enumerate all values at runtime:

```xpp
DictEnum dictEnum = new DictEnum(enumNum(SalesStatus));
for (int i = 0; i < dictEnum.values(); i++)
{
    info(strFmt("Value: %1, Name: %2, Label: %3",
        dictEnum.index2Value(i),
        dictEnum.index2Name(i),
        dictEnum.index2Label(i)));
}
```

### Extension Not Appearing

1. Verify base enum has `IsExtensible = true`
2. Check CRLF line endings
3. Rebuild the model
4. Restart Visual Studio, then deploy (UDE) or restart IIS (classic dev VM)

## Checklist

- [ ] Verify base enum is extensible
- [ ] Create AxEnumExtension with proper naming
- [ ] Use high integer values (100+) for new entries
- [ ] Add labels to label file
- [ ] Run the encoding check on every XML file written (`tools/Test-D365Encoding.ps1 -Fix`, or the snippet above)
- [ ] Add to .rnrproj file
- [ ] Create CoC extensions to handle custom values in base code
- [ ] Build and verify values appear in AOT
- [ ] Test enum values work correctly at runtime
