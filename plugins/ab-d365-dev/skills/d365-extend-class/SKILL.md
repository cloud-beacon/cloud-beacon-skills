---
name: d365-extend-class
description: Extend an existing D365 Finance & Operations class using Chain of Command (CoC) — wrapping base methods or adding new methods without modifying the base. Use whenever the user asks to extend, wrap, or hook a base class (e.g. SalesFormLetter, InventMov_Transfer), write Chain of Command code, or add CoC overrides. Do not use for new classes — see d365-new-class for that.
---

# D365 F&O: Extend Existing Class (Chain of Command)

You are helping extend an existing class in D365 Finance & Operations using Chain of Command (CoC). This wraps or adds methods to a base class WITHOUT modifying the original.

**Important:** This skill is for extending BASE objects (Microsoft or other ISV classes). To create a NEW class in your model, use the `d365-new-class` skill instead.

## Gather Requirements

Ask the user for:
1. **Base class** to extend (e.g., `SalesFormLetter`, `InventMov_Transfer`)
2. **Methods to override** (wrap existing methods)
3. **New methods to add** (extend functionality)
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
- `get_object_info` on the base class: copy the exact signature (access modifier, return type, parameters and defaults) of every method you wrap. Don't wrap methods that are private or marked `[Hookable(false)]`.
- `extension_info` on the base class: list the existing Chain of Command wrappers. If our model already has an extension class for it, add the method there; don't create a second class or wrap the same method twice.

**After writing (verify loop):**
1. Run the encoding check on the files you wrote (above).
2. `update_symbol_index` for the changed files, then `verify_d365fo_project` to confirm they're on disk and listed in the `.rnrproj`.
3. `build_d365fo_project` for the model. Fix the errors and build again. Stop after 3 failed attempts on the same error and report it.
4. `run_bp_check`, and fix new best-practice warnings in code we own.
5. Once per work item, not after every file: deploy to the dev environment (first run `tools/Test-D365Version.ps1` if the repo has it, and stop on a mismatch), then run the relevant SysTest classes with `run_systest_class`.

Without the MCP tools, build in Visual Studio and fix every error before you finish.

## Extension Naming Convention

Use the project's naming rules (`AGENTS.md` → Extension Policy). If the project has none, use `<prefix><Kind>_<BaseName>_Extension`:

| Extends | Pattern | Example |
|---------|---------|---------|
| Class | `<prefix>Class_<Class>_Extension` | `abClass_SalesFormLetter_Extension` |
| Table | `<prefix>Table_<Table>_Extension` | `abTable_SalesTable_Extension` |
| Form | `<prefix>Form_<Form>_Extension` | `abForm_SalesTable_Extension` |
| Form data source | `<prefix>FormDS_<Form>_<DataSource>_Extension` | `abFormDS_SalesTable_SalesTable_Extension` |
| Form control | `<prefix>FormCtrl_<Form>_<Control>_Extension` | `abFormCtrl_SalesTable_SalesId_Extension` |
| Data entity | `<prefix>Entity_<Entity>_Extension` | `abEntity_SalesOrderEntity_Extension` |

**The class name must end in `_Extension`.** The compiler rejects any other ending ("Invalid extension class name"), so a name like `abClass_SalesFormLetter_Extension` does not build.

## Chain of Command Template

```xml
<?xml version="1.0" encoding="utf-8"?>
<AxClass xmlns:i="http://www.w3.org/2001/XMLSchema-instance">
	<Name>abClass_SalesFormLetter_Extension</Name>
	<SourceCode>
		<Declaration><![CDATA[
/// <summary>
/// Extension class for SalesFormLetter using Chain of Command.
/// </summary>
[ExtensionOf(classStr(SalesFormLetter))]
final class abClass_SalesFormLetter_Extension
{
}
]]></Declaration>
		<Methods>
			<Method>
				<Name>run</Name>
				<Source><![CDATA[
    public void run()
    {
        // Pre-execution logic
        this.abBeforeRun();

        next run();

        // Post-execution logic
        this.abAfterRun();
    }

]]></Source>
			</Method>
			<Method>
				<Name>abBeforeRun</Name>
				<Source><![CDATA[
    /// <summary>
    /// Custom logic executed before base run().
    /// </summary>
    private void abBeforeRun()
    {
        // Custom pre-processing
    }

]]></Source>
			</Method>
			<Method>
				<Name>abAfterRun</Name>
				<Source><![CDATA[
    /// <summary>
    /// Custom logic executed after base run().
    /// </summary>
    private void abAfterRun()
    {
        // Custom post-processing
    }

]]></Source>
			</Method>
		</Methods>
	</SourceCode>
</AxClass>
```

## Key Rules for Chain of Command

### Required Elements

1. **`[ExtensionOf(...)]` attribute** - Specifies the target class
2. **`final` class modifier** - Extension classes must be final
3. **`next` keyword** - Calls the base implementation (for wrapped methods)

### The `next` Keyword

```xpp
// CORRECT - always call next for wrapped methods
public void myMethod()
{
    // Pre-logic (before base)

    next myMethod(); // Calls base + any other extensions

    // Post-logic (after base)
}

// For methods with return values
public boolean validate()
{
    boolean ret = next validate();

    if (ret)
    {
        ret = this.abCustomValidation();
    }

    return ret;
}

// For methods with parameters
public void doSomething(str _param1, int _param2)
{
    // Can modify parameters before passing to base
    str modifiedParam = this.abProcessParam(_param1);

    next doSomething(modifiedParam, _param2);
}
```

### Adding New Methods

New methods don't use `next` - they're just regular methods:

```xpp
/// <summary>
/// New custom method added by extension.
/// </summary>
public str abGetCustomValue()
{
    // This is a completely new method
    return "Custom value";
}
```

## Common Extension Patterns

### Wrapping with Pre/Post Logic

```xml
<Method>
	<Name>insert</Name>
	<Source><![CDATA[
    public void insert()
    {
        // Pre-insert validation or field population
        this.abPopulateDefaultFields();

        next insert();

        // Post-insert logging or related record creation
        this.abLogInsert();
    }

]]></Source>
</Method>
```

### Conditional Bypass

```xml
<Method>
	<Name>validateWrite</Name>
	<Source><![CDATA[
    public boolean validateWrite()
    {
        // Skip validation under certain conditions
        if (this.abShouldSkipValidation())
        {
            return true;
        }

        boolean ret = next validateWrite();

        if (ret)
        {
            ret = this.abAdditionalValidation();
        }

        return ret;
    }

]]></Source>
</Method>
```

### Extending Static Methods

```xml
<Method>
	<Name>main</Name>
	<Source><![CDATA[
    public static void main(Args _args)
    {
        // Pre-main logic

        next main(_args);

        // Post-main logic
    }

]]></Source>
</Method>
```

### Accessing Private Members via Wrapper Methods

You cannot directly access private members. Use protected/public methods or create wrapper approach:

```xpp
// If base class has: private str myPrivateField;
// You CANNOT access it directly

// Instead, rely on public/protected methods if available
// Or use SysDictClass to access via reflection (use sparingly)
```

## Extension Target Types

### Class Extension

```xpp
[ExtensionOf(classStr(SalesFormLetter))]
final class abClass_SalesFormLetter_Extension
```

### Table Extension (for table methods)

```xpp
[ExtensionOf(tableStr(SalesTable))]
final class abTable_SalesTable_Extension
```

### Form Extension

```xpp
[ExtensionOf(formStr(SalesTable))]
final class abForm_SalesTable_Extension
```

### Form Data Source Extension

```xpp
[ExtensionOf(formDataSourceStr(SalesTable, SalesTable))]
final class abFormDS_SalesTable_SalesTable_Extension
```

### Form Control Extension

```xpp
[ExtensionOf(formControlStr(SalesTable, SalesId))]
final class abFormCtrl_SalesTable_SalesId_Extension
```

### Data Entity Extension

```xpp
[ExtensionOf(dataEntityViewStr(SalesOrderEntity))]
final class abEntity_SalesOrderEntity_Extension
```

## Complete Extension Example

```xml
<?xml version="1.0" encoding="utf-8"?>
<AxClass xmlns:i="http://www.w3.org/2001/XMLSchema-instance">
	<Name>abClass_InventMovement_Extension</Name>
	<SourceCode>
		<Declaration><![CDATA[
/// <summary>
/// Extension class for InventMovement to add PLM integration.
/// </summary>
[ExtensionOf(classStr(InventMovement))]
final class abClass_InventMovement_Extension
{
}
]]></Declaration>
		<Methods>
			<Method>
				<Name>checkDimPhysical</Name>
				<Source><![CDATA[
    protected boolean checkDimPhysical(
        InventDim _inventDim,
        boolean _checkOnlyPhysicalDimensions)
    {
        boolean ret = next checkDimPhysical(_inventDim, _checkOnlyPhysicalDimensions);

        if (ret)
        {
            ret = this.abValidatePLMDimensions(_inventDim);
        }

        return ret;
    }

]]></Source>
			</Method>
			<Method>
				<Name>abValidatePLMDimensions</Name>
				<Source><![CDATA[
    /// <summary>
    /// Validates inventory dimensions against PLM requirements.
    /// </summary>
    /// <param name="_inventDim">The inventory dimensions to validate.</param>
    /// <returns>true if valid; otherwise, false.</returns>
    private boolean abValidatePLMDimensions(InventDim _inventDim)
    {
        boolean ret = true;

        // Custom PLM validation logic
        if (this.abRequiresPLMValidation())
        {
            // Validation implementation
        }

        return ret;
    }

]]></Source>
			</Method>
			<Method>
				<Name>abRequiresPLMValidation</Name>
				<Source><![CDATA[
    /// <summary>
    /// Determines if PLM validation is required.
    /// </summary>
    /// <returns>true if PLM validation is required; otherwise, false.</returns>
    private boolean abRequiresPLMValidation()
    {
        // Check if PLM feature is enabled
        return abPLMIntegrationFeature::isEnabled();
    }

]]></Source>
			</Method>
		</Methods>
	</SourceCode>
</AxClass>
```

## What CAN'T Be Extended

1. **Private methods** - Cannot be wrapped (only public/protected)
2. **Final methods** - Methods marked `[Wrappable(false)]` or `final`
3. **Static constructors** - `new()` with `static` modifier
4. **Delegates** - Use event handlers instead
5. **Private fields** - Cannot access directly

## Alternative: Event Handlers

For methods that can't be wrapped, use event handlers:

```xpp
/// <summary>
/// Event handler for SalesTable onInserting.
/// </summary>
[DataEventHandler(tableStr(SalesTable), DataEventType::Inserting)]
public static void SalesTable_onInserting(Common _sender, DataEventArgs _args)
{
    SalesTable salesTable = _sender as SalesTable;
    // Handle inserting event
}
```

## Visual Studio Project File (.rnrproj)

Add to the ItemGroup:

```xml
<Content Include="AxClass\abClass_SalesFormLetter_Extension.xml">
  <SubType>Content</SubType>
  <Name>abClass_SalesFormLetter_Extension</Name>
  <Link>Classes\abClass_SalesFormLetter_Extension</Link>
</Content>
```

## Debugging Chain of Command

1. **Call stack** shows all extensions in chain
2. **Breakpoints** work in extension methods
3. **`next` calls** appear as separate stack frames
4. **Order** of extensions is non-deterministic (don't rely on it)

## Checklist

- [ ] Identify base class/table/form to extend
- [ ] Determine which methods to wrap
- [ ] Create extension class with `[ExtensionOf(...)]` attribute
- [ ] Mark class as `final`
- [ ] Use `next` keyword for wrapped methods
- [ ] Add new methods without `next`
- [ ] Run the encoding check on every XML file written (`tools/Test-D365Encoding.ps1 -Fix`, or the snippet above)
- [ ] Add to .rnrproj file
- [ ] Build and test extension behavior
- [ ] Verify `next` is called in all wrapped methods
