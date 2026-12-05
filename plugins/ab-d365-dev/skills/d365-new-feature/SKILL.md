---
name: d365-new-feature
description: Create a new Feature Management class in D365 Finance & Operations to gate functionality behind the Feature Management workspace. Use whenever the user asks to create, add, or set up a feature flag, Feature Management entry, gated feature, or toggleable capability in D365 / X++.
---

# D365 F&O: Create Feature Management Class

You are helping create a Feature Management class in D365 Finance & Operations to gate functionality behind the Feature Management workspace.

## Gather Requirements

Ask the user for:
1. **Feature class name** (e.g., `MyFeatureClass`)
2. **Feature display name** (shown in Feature Management UI)
3. **Feature summary/description**
4. **Module** (usually ISV for custom features)
5. **Enabled by default?** (typically No for new features)
6. **Can be disabled?** (typically Yes)
7. **Label file ID** for labels
8. **Visual Studio project file path** (.rnrproj)

## Critical Requirements

**The feature class MUST be declared `internal final class`.** Without BOTH modifiers, the MEF discovery mechanism will silently skip the class — it compiles without errors but the feature never appears in Feature Management. This is the single most common cause of "my feature doesn't show up."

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

**After writing (verify loop):**
1. Run the encoding check on the files you wrote (above).
2. `update_symbol_index` for the changed files, then `verify_d365fo_project` to confirm they're on disk and listed in the `.rnrproj`.
3. `build_d365fo_project` for the model. Fix the errors and build again. Stop after 3 failed attempts on the same error and report it.
4. `run_bp_check`, and fix new best-practice warnings in code we own.
5. Once per work item, not after every file: deploy to the dev environment (first run `tools/Test-D365Version.ps1` if the repo has it, and stop on a mismatch), then run the relevant SysTest classes with `run_systest_class`.

Without the MCP tools, build in Visual Studio and fix every error before you finish.

## AxClass Template

```xml
<?xml version="1.0" encoding="utf-8"?>
<AxClass xmlns:i="http://www.w3.org/2001/XMLSchema-instance">
	<Name>MyFeatureClass</Name>
	<SourceCode>
		<Declaration><![CDATA[
using System.ComponentModel.Composition;
using Microsoft.Dynamics.ApplicationPlatform.FeatureExposure;
using Microsoft.Dynamics.BusinessPlatform.SharedTypes;
using Microsoft.Dynamics.ApplicationPlatform.FeatureExposure.Implementation;

/// <summary>
/// Feature management class for My Feature.
/// </summary>
[ExportAttribute(identifierStr(Microsoft.Dynamics.ApplicationPlatform.FeatureExposure.IFeatureMetadata))]
internal final class MyFeatureClass implements IFeatureMetadata, IFeatureLifecycle
{
    static MyFeatureClass featureInstance;
}
]]></Declaration>
		<Methods>
			<Method>
				<Name>instance</Name>
				<Source><![CDATA[
    [Hookable(false)]
    public static MyFeatureClass instance()
    {
        if (!featureInstance)
        {
            featureInstance = new MyFeatureClass();
        }
        return featureInstance;
    }

]]></Source>
			</Method>
			<Method>
				<Name>isEnabled</Name>
				<Source><![CDATA[
    /// <summary>
    /// Checks if this feature is enabled.
    /// </summary>
    /// <returns>true if enabled; otherwise, false.</returns>
    public static boolean isEnabled()
    {
        return Dynamics.AX.Application.FeatureStateProvider::isFeatureEnabled(MyFeatureClass::instance());
    }

]]></Source>
			</Method>
			<Method>
				<Name>label</Name>
				<Source><![CDATA[
    [Hookable(false)]
    public FeatureLabelId label()
    {
        return literalStr("@LabelFile:MyFeatureLabel");
    }

]]></Source>
			</Method>
			<Method>
				<Name>module</Name>
				<Source><![CDATA[
    [Hookable(false)]
    public int module()
    {
        return FeatureModuleV0::ISV;
    }

]]></Source>
			</Method>
			<Method>
				<Name>summary</Name>
				<Source><![CDATA[
    [Hookable(false)]
    public FeatureLabelId summary()
    {
        return literalStr("@LabelFile:MyFeatureSummary");
    }

]]></Source>
			</Method>
			<Method>
				<Name>isEnabledByDefault</Name>
				<Source><![CDATA[
    [Hookable(false)]
    public boolean isEnabledByDefault()
    {
        return false;
    }

]]></Source>
			</Method>
			<Method>
				<Name>canDisable</Name>
				<Source><![CDATA[
    [Hookable(false)]
    public boolean canDisable()
    {
        return true;
    }

]]></Source>
			</Method>
			<Method>
				<Name>learnMoreUrl</Name>
				<Source><![CDATA[
    public WebSiteURL learnMoreUrl()
    {
        return '';
    }

]]></Source>
			</Method>
			<Method>
				<Name>onEnabled</Name>
				<Source><![CDATA[
    public void onEnabled()
    {
        // Called when feature is enabled
        // Add initialization logic here if needed
    }

]]></Source>
			</Method>
			<Method>
				<Name>onDisabled</Name>
				<Source><![CDATA[
    public void onDisabled()
    {
        // Called when feature is disabled
        // Add cleanup logic here if needed
    }

]]></Source>
			</Method>
			<Method>
				<Name>featureStage</Name>
				<Source><![CDATA[
    public FeatureLifecycleStage featureStage()
    {
        return FeatureLifecycleStage::Released;
    }

]]></Source>
			</Method>
		</Methods>
	</SourceCode>
</AxClass>
```

## Key Requirements Explained

### Class Declaration

```xpp
[ExportAttribute(identifierStr(Microsoft.Dynamics.ApplicationPlatform.FeatureExposure.IFeatureMetadata))]
internal final class MyFeatureClass implements IFeatureMetadata, IFeatureLifecycle
```

| Element | Requirement |
|---------|-------------|
| `[ExportAttribute(...)]` | Required for MEF discovery |
| `internal` | **REQUIRED** - Class must not be public |
| `final` | **REQUIRED** - Class must be sealed |
| `IFeatureMetadata` | Interface with label, summary, module methods |
| `IFeatureLifecycle` | Optional - adds onEnabled/onDisabled/featureStage |

### Module Constants

The `FeatureModuleV0` enum is **NOT extensible**. Use the appropriate value:

| Value | Display Name | Use For |
|-------|--------------|---------|
| `FeatureModuleV0::ISV` | Third party | **Custom/ISV features** |
| `FeatureModuleV0::ProductInformationManagement` | Product information management | PIM features |
| `FeatureModuleV0::InventoryManagement` | Inventory management | Inventory features |
| `FeatureModuleV0::AccountsReceivable` | Accounts receivable | AR features |
| `FeatureModuleV0::AccountsPayable` | Accounts payable | AP features |
| `FeatureModuleV0::GeneralLedger` | General ledger | GL features |
| `FeatureModuleV0::Warehouse` | Warehouse management | WMS features |

### Feature Lifecycle Stages

```xpp
public FeatureLifecycleStage featureStage()
{
    return FeatureLifecycleStage::Released;
}
```

| Stage | Meaning |
|-------|---------|
| `Preview` | Early testing, may change |
| `Released` | Generally available |
| `MandatoryByDate` | Will become mandatory |

### Label References

**CRITICAL:** Use `literalStr()` for label references in feature classes:

```xpp
// CORRECT
return literalStr("@LabelFile:MyFeatureLabel");

// WRONG - will not work
return "@LabelFile:MyFeatureLabel";
return "@MyFeatureLabel";
```

### Method Attributes

All methods should have `[Hookable(false)]` to prevent extension hooks:

```xpp
[Hookable(false)]
public FeatureLabelId label()
```

## Linking Menu Items to the Feature

Add `<FeatureClass>` to menu items to hide them when the feature is disabled:

```xml
<AxMenuItemDisplay xmlns:i="http://www.w3.org/2001/XMLSchema-instance"
                   xmlns="Microsoft.Dynamics.AX.Metadata.V1">
	<Name>MyForm</Name>
	<FeatureClass>MyFeatureClass</FeatureClass>
	<Label>@LabelFile:MyFormLabel</Label>
	<Object>MyForm</Object>
	<!-- ... -->
</AxMenuItemDisplay>
```

**Note:** `<FeatureClass>` goes directly after `<Name>`.

## Checking Feature State in X++ Code

```xpp
if (MyFeatureClass::isEnabled())
{
    // Feature-gated logic
}
else
{
    // Fallback or skip
}
```

## Visual Studio Project File (.rnrproj)

Add to the ItemGroup:

```xml
<Content Include="AxClass\MyFeatureClass.xml">
  <SubType>Content</SubType>
  <Name>MyFeatureClass</Name>
  <Link>Classes\MyFeatureClass</Link>
</Content>
```

## Labels

Add to your label file:

```
MyFeatureLabel=My Feature Name
 ;Feature display name shown in Feature Management
MyFeatureSummary=Enables the My Feature functionality including XYZ capabilities.
 ;Feature summary description
```

## Post-Creation Steps

1. **Build** the model in Visual Studio
2. **Deploy** to the environment (UDE), or on a classic dev VM restart IIS (`iisreset`) or the AOS
3. Go to **Feature Management** workspace
4. Click **Check for updates** button
5. Search for your feature by name
6. Enable/disable as needed

## Troubleshooting

### Feature Not Appearing in Feature Management

Most common causes (in order of likelihood):

1. **Class not `internal final`** - This is the #1 cause. Check the declaration.
2. **Missing `[ExportAttribute]`** - MEF won't discover the class.
3. **Build not deployed** - Deploy (UDE) or restart IIS (classic dev VM) after the building.
4. **Didn't click "Check for updates"** - Feature list is cached.

### Feature Toggle Not Taking Effect

- Verify menu items have `<FeatureClass>MyFeatureClass</FeatureClass>`
- Check that X++ code uses `MyFeatureClass::isEnabled()` correctly
- Clear browser cache and refresh

## Checklist

- [ ] Create AxClass with `internal final class` declaration
- [ ] Include all required methods (label, summary, module, isEnabled, etc.)
- [ ] Use `literalStr()` for label references
- [ ] Add `[Hookable(false)]` to methods
- [ ] Add labels to label file
- [ ] Run the encoding check on every XML file written (`tools/Test-D365Encoding.ps1 -Fix`, or the snippet above)
- [ ] Add class to .rnrproj file
- [ ] Build, then deploy (UDE) or restart IIS (classic dev VM)
- [ ] Click "Check for updates" in Feature Management
- [ ] Link menu items to feature class (optional)
- [ ] Test enable/disable behavior
