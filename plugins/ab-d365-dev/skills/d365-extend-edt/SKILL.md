---
name: d365-extend-edt
description: Extend an existing D365 Finance & Operations EDT by modifying allowed properties (Label, HelpText, StringSize, FormHelp). Use whenever the user asks to extend an existing EDT, change properties on a base EDT (e.g. Description, ItemId), or create an EDT extension. Do not use for new EDTs — see d365-new-edt for that.
---

# D365 F&O: Extend Existing EDT

You are helping extend an existing Extended Data Type (EDT) in D365 Finance & Operations using EDT extensions. This modifies properties of a base EDT WITHOUT modifying the original.

**Important:** This skill is for extending BASE objects (Microsoft or other ISV EDTs). To create a NEW EDT in your model, use the `d365-new-edt` skill instead.

**Note:** EDT extensions have LIMITED capabilities compared to other extensions. You can only modify certain properties, not add new ones.

## Gather Requirements

Ask the user for:
1. **Base EDT** to extend (e.g., `Description`, `ItemId`)
2. **Properties to modify** (Label, HelpText, StringSize, FormHelp, etc.)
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
- `get_object_info` on the base EDT: use the exact names it returns and properties rather than names from memory.
- `extension_info` on the base EDT: if our model already extends it, add to that extension instead of creating a second one, and avoid names or values that clash with extensions in other models.

**After writing (verify loop):**
1. Run the encoding check on the files you wrote (above).
2. `update_symbol_index` for the changed files, then `verify_d365fo_project` to confirm they're on disk and listed in the `.rnrproj`.
3. `build_d365fo_project` for the model. Fix the errors and build again. Stop after 3 failed attempts on the same error and report it.
4. `run_bp_check`, and fix new best-practice warnings in code we own.
5. Once per work item, not after every file: deploy to the dev environment (first run `tools/Test-D365Version.ps1` if the repo has it, and stop on a mismatch), then run the relevant SysTest classes with `run_systest_class`.

Without the MCP tools, build in Visual Studio and fix every error before you finish.

## Extension Naming Convention

Use the project's naming rules (`AGENTS.md` → Extension Policy). If the project has none, name the extension after the base EDT and the model:

```
<BaseEdtName>.<ModelName>
```

Examples (model `AltaBeacon`):
- `Description.AltaBeacon`
- `ItemId.AltaBeacon`

## AxEdtExtension Template

```xml
<?xml version="1.0" encoding="utf-8"?>
<AxEdtExtension xmlns:i="http://www.w3.org/2001/XMLSchema-instance">
	<Name>Description.AltaBeacon</Name>
	<PropertyModifications>
		<AxEdtExtensionPropertyModification>
			<Name>Label</Name>
			<Value>@AltaBeacon:ExtendedDescriptionLabel</Value>
		</AxEdtExtensionPropertyModification>
		<AxEdtExtensionPropertyModification>
			<Name>HelpText</Name>
			<Value>@AltaBeacon:ExtendedDescriptionHelp</Value>
		</AxEdtExtensionPropertyModification>
	</PropertyModifications>
</AxEdtExtension>
```

## Properties That CAN Be Modified

| Property | Description | Applicable To |
|----------|-------------|---------------|
| `Label` | Display label | All EDTs |
| `HelpText` | Tooltip/help text | All EDTs |
| `FormHelp` | Form opened for lookup | All EDTs |
| `DisplayLength` | Display width | String, Int, Real |
| `StringSize` | Maximum length | String EDTs only |
| `ReferenceTable` | Lookup table | All EDTs |

## Properties That CANNOT Be Modified

- **Base type** (String, Int, Real, etc.)
- **Extends** (parent EDT)
- **Array element count**
- **Enum type** (for enum EDTs)

If you need to change these, create a NEW EDT instead.

## Common Extension Scenarios

### Extending String Size

```xml
<?xml version="1.0" encoding="utf-8"?>
<AxEdtExtension xmlns:i="http://www.w3.org/2001/XMLSchema-instance">
	<Name>Description.AltaBeacon</Name>
	<PropertyModifications>
		<AxEdtExtensionPropertyModification>
			<Name>StringSize</Name>
			<Value>120</Value>
		</AxEdtExtensionPropertyModification>
	</PropertyModifications>
</AxEdtExtension>
```

**Warning:** Increasing StringSize affects database column size. This requires a database sync and may fail if existing data exceeds the original size.

### Adding Custom Lookup

```xml
<?xml version="1.0" encoding="utf-8"?>
<AxEdtExtension xmlns:i="http://www.w3.org/2001/XMLSchema-instance">
	<Name>ItemId.AltaBeacon</Name>
	<PropertyModifications>
		<AxEdtExtensionPropertyModification>
			<Name>FormHelp</Name>
			<Value>abItemLookup</Value>
		</AxEdtExtensionPropertyModification>
	</PropertyModifications>
</AxEdtExtension>
```

### Changing Reference Table

```xml
<?xml version="1.0" encoding="utf-8"?>
<AxEdtExtension xmlns:i="http://www.w3.org/2001/XMLSchema-instance">
	<Name>abCustomId.AltaBeacon</Name>
	<PropertyModifications>
		<AxEdtExtensionPropertyModification>
			<Name>ReferenceTable</Name>
			<Value>abCustomTable</Value>
		</AxEdtExtensionPropertyModification>
	</PropertyModifications>
</AxEdtExtension>
```

### Multiple Property Modifications

```xml
<?xml version="1.0" encoding="utf-8"?>
<AxEdtExtension xmlns:i="http://www.w3.org/2001/XMLSchema-instance">
	<Name>Description.AltaBeacon</Name>
	<PropertyModifications>
		<AxEdtExtensionPropertyModification>
			<Name>Label</Name>
			<Value>@AltaBeacon:EnhancedDescription</Value>
		</AxEdtExtensionPropertyModification>
		<AxEdtExtensionPropertyModification>
			<Name>HelpText</Name>
			<Value>@AltaBeacon:EnhancedDescriptionHelp</Value>
		</AxEdtExtensionPropertyModification>
		<AxEdtExtensionPropertyModification>
			<Name>StringSize</Name>
			<Value>100</Value>
		</AxEdtExtensionPropertyModification>
		<AxEdtExtensionPropertyModification>
			<Name>DisplayLength</Name>
			<Value>50</Value>
		</AxEdtExtensionPropertyModification>
	</PropertyModifications>
</AxEdtExtension>
```

## When to Use EDT Extension vs New EDT

### Use EDT Extension When:
- Changing labels/help text for localization
- Increasing string size for existing EDT
- Adding custom lookup form
- Modifying display properties

### Create New EDT When:
- Need different base type
- Need to extend a different parent EDT
- Need fundamentally different behavior
- Base EDT changes would break other functionality

## Alternative: Create Derived EDT

Instead of extending, you can create a new EDT that extends the base:

```xml
<?xml version="1.0" encoding="utf-8"?>
<AxEdt xmlns:i="http://www.w3.org/2001/XMLSchema-instance" xmlns="" i:type="AxEdtString">
	<Name>abEnhancedDescription</Name>
	<Extends>Description</Extends>
	<Label>@AltaBeacon:EnhancedDescription</Label>
	<HelpText>@AltaBeacon:EnhancedDescriptionHelp</HelpText>
	<StringSize>120</StringSize>
</AxEdt>
```

This creates a NEW EDT that inherits from Description but has custom properties. Use this on new fields in your tables rather than modifying the base EDT.

## Visual Studio Project File (.rnrproj)

Add to the ItemGroup:

```xml
<Content Include="AxEdtExtension\Description.AltaBeacon.xml">
  <SubType>Content</SubType>
  <Name>Description.AltaBeacon</Name>
  <Link>EDT Extensions\Description.AltaBeacon</Link>
</Content>
```

## Labels

Add to your label file:

```
ExtendedDescriptionLabel=Enhanced Description
 ;Extended EDT label
ExtendedDescriptionHelp=Enter an enhanced description with additional details
 ;Extended EDT help text
```

## Impact Considerations

### StringSize Changes
- **Increasing:** Safe, but requires DB sync. Large increases may impact performance.
- **Decreasing:** DANGEROUS - may truncate existing data. Avoid in production.

### Label/HelpText Changes
- Affects ALL fields using this EDT across the system
- Consider if this is really what you want
- May affect other ISV modules using the same EDT

### FormHelp Changes
- Changes lookup behavior for ALL fields using this EDT
- May break expected functionality in other areas

## Best Practice: Prefer Derived EDTs

In most cases, creating a **derived EDT** (new EDT that extends the base) is safer than extending the base EDT directly:

1. Your changes only affect fields using YOUR EDT
2. No risk of breaking other modules
3. Clear separation of customizations
4. Easier to track what you've changed

Reserve EDT extensions for cases where you truly need to change behavior across ALL usages of the base EDT.

## Checklist

- [ ] Confirm EDT extension is the right approach (vs derived EDT)
- [ ] Identify properties to modify
- [ ] Create AxEdtExtension with proper naming
- [ ] Add property modifications
- [ ] Consider impact on all fields using this EDT
- [ ] Add labels to label file
- [ ] Run the encoding check on every XML file written (`tools/Test-D365Encoding.ps1 -Fix`, or the snippet above)
- [ ] Add to .rnrproj file
- [ ] Sync database (if StringSize changed)
- [ ] Test affected forms and reports
