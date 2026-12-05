---
name: d365-security
description: Build a D365 Finance & Operations security model following Role → Duty → Privilege → Entry Point. Use whenever the user asks to set up, scaffold, or wire security for a functional area — privileges, duties, roles, securing forms/menu items/data entities, or Maintain vs View access.
---

# D365 F&O: Create Security Model

You are helping create a security model in D365 Finance & Operations following the Role → Duty → Privilege → Entry Point hierarchy.

## Gather Requirements

Ask the user for:
1. **Functional area name** (e.g., `MyArea`)
2. **Entry points to secure** (forms, menu items, data entities)
3. **Access levels needed** (Maintain = full CRUD, View = read-only)
4. **Label file ID** to use
5. **Visual Studio project file path** (.rnrproj)

## Security Hierarchy

```
Role (assigned to users)
  └── Duty (functional grouping)
        └── Privilege (specific permission)
              └── Entry Point (menu item, form, entity)
```

**Best Practice:** Create matching Maintain/View pairs at each level.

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
- `security_info` on each entry point you secure (menu items, data entities, services): see which privileges, duties and roles already grant it, and reuse them where they fit.
- `search` for the name you plan to use, to confirm nothing by that name exists yet, and `validate_object_naming` to check it against the project's prefix and naming rules.

**After writing (verify loop):**
1. Run the encoding check on the files you wrote (above).
2. `update_symbol_index` for the changed files, then `verify_d365fo_project` to confirm they're on disk and listed in the `.rnrproj`.
3. `build_d365fo_project` for the model. Fix the errors and build again. Stop after 3 failed attempts on the same error and report it.
4. `run_bp_check`, and fix new best-practice warnings in code we own.
5. Once per work item, not after every file: deploy to the dev environment (first run `tools/Test-D365Version.ps1` if the repo has it, and stop on a mismatch), then run the relevant SysTest classes with `run_systest_class`.

Without the MCP tools, build in Visual Studio and fix every error before you finish.

## Privilege Templates

### Maintain Privilege (Full CRUD via Menu Item)

```xml
<?xml version="1.0" encoding="utf-8"?>
<AxSecurityPrivilege xmlns:i="http://www.w3.org/2001/XMLSchema-instance">
	<Name>MyAreaMaintain</Name>
	<Label>@LabelFile:MyAreaMaintainLabel</Label>
	<DataEntityPermissions />
	<DirectAccessPermissions />
	<EntryPoints>
		<AxSecurityEntryPointReference>
			<Name>MyAreaForm</Name>
			<Grant>
				<Correct>Allow</Correct>
				<Create>Allow</Create>
				<Delete>Allow</Delete>
				<Read>Allow</Read>
				<Update>Allow</Update>
			</Grant>
			<ObjectName>MyAreaForm</ObjectName>
			<ObjectType>MenuItemDisplay</ObjectType>
			<Forms />
		</AxSecurityEntryPointReference>
	</EntryPoints>
	<FormControlOverrides />
</AxSecurityPrivilege>
```

### View Privilege (Read-Only via Menu Item)

```xml
<?xml version="1.0" encoding="utf-8"?>
<AxSecurityPrivilege xmlns:i="http://www.w3.org/2001/XMLSchema-instance">
	<Name>MyAreaView</Name>
	<Label>@LabelFile:MyAreaViewLabel</Label>
	<DataEntityPermissions />
	<DirectAccessPermissions />
	<EntryPoints>
		<AxSecurityEntryPointReference>
			<Name>MyAreaForm</Name>
			<Grant>
				<Read>Allow</Read>
			</Grant>
			<ObjectName>MyAreaForm</ObjectName>
			<ObjectType>MenuItemDisplay</ObjectType>
			<Forms />
		</AxSecurityEntryPointReference>
	</EntryPoints>
	<FormControlOverrides />
</AxSecurityPrivilege>
```

### Privilege for Action Menu Item (Batch Job)

```xml
<?xml version="1.0" encoding="utf-8"?>
<AxSecurityPrivilege xmlns:i="http://www.w3.org/2001/XMLSchema-instance">
	<Name>MyAreaProcessRun</Name>
	<Label>@LabelFile:MyAreaProcessRunLabel</Label>
	<DataEntityPermissions />
	<DirectAccessPermissions />
	<EntryPoints>
		<AxSecurityEntryPointReference>
			<Name>MyAreaProcess</Name>
			<Grant>
				<Read>Allow</Read>
			</Grant>
			<ObjectName>MyAreaProcess</ObjectName>
			<ObjectType>MenuItemAction</ObjectType>
			<Forms />
		</AxSecurityEntryPointReference>
	</EntryPoints>
	<FormControlOverrides />
</AxSecurityPrivilege>
```

### Privilege for Data Entity

```xml
<?xml version="1.0" encoding="utf-8"?>
<AxSecurityPrivilege xmlns:i="http://www.w3.org/2001/XMLSchema-instance">
	<Name>MyAreaEntityMaintain</Name>
	<Label>@LabelFile:MyAreaEntityMaintainLabel</Label>
	<DataEntityPermissions>
		<AxSecurityDataEntityPermission>
			<Grant>
				<Correct>Allow</Correct>
				<Create>Allow</Create>
				<Delete>Allow</Delete>
				<Read>Allow</Read>
				<Update>Allow</Update>
			</Grant>
			<Name>MyAreaEntity</Name>
			<Fields />
			<Methods />
		</AxSecurityDataEntityPermission>
	</DataEntityPermissions>
	<DirectAccessPermissions />
	<EntryPoints />
	<FormControlOverrides />
</AxSecurityPrivilege>
```

### Entry Point Object Types

| ObjectType | Use For |
|------------|---------|
| `MenuItemDisplay` | Display menu items (open forms) |
| `MenuItemAction` | Action menu items (run classes/batch) |
| `MenuItemOutput` | Output menu items (reports) |

## Duty Templates

### Maintain Duty

```xml
<?xml version="1.0" encoding="utf-8"?>
<AxSecurityDuty xmlns:i="http://www.w3.org/2001/XMLSchema-instance">
	<Name>MyAreaDutyMaintain</Name>
	<Label>@LabelFile:MyAreaDutyMaintainLabel</Label>
	<Privileges>
		<AxSecurityPrivilegeReference>
			<Name>MyAreaMaintain</Name>
		</AxSecurityPrivilegeReference>
		<AxSecurityPrivilegeReference>
			<Name>MyAreaEntityMaintain</Name>
		</AxSecurityPrivilegeReference>
		<AxSecurityPrivilegeReference>
			<Name>MyAreaProcessRun</Name>
		</AxSecurityPrivilegeReference>
	</Privileges>
</AxSecurityDuty>
```

### View Duty

```xml
<?xml version="1.0" encoding="utf-8"?>
<AxSecurityDuty xmlns:i="http://www.w3.org/2001/XMLSchema-instance">
	<Name>MyAreaDutyView</Name>
	<Label>@LabelFile:MyAreaDutyViewLabel</Label>
	<Privileges>
		<AxSecurityPrivilegeReference>
			<Name>MyAreaView</Name>
		</AxSecurityPrivilegeReference>
		<AxSecurityPrivilegeReference>
			<Name>MyAreaEntityView</Name>
		</AxSecurityPrivilegeReference>
	</Privileges>
</AxSecurityDuty>
```

## Role Templates

### Maintain Role

```xml
<?xml version="1.0" encoding="utf-8"?>
<AxSecurityRole xmlns:i="http://www.w3.org/2001/XMLSchema-instance">
	<Name>MyAreaRoleMaintain</Name>
	<Label>@LabelFile:MyAreaRoleMaintainLabel</Label>
	<Duties>
		<AxSecurityDutyReference>
			<Name>MyAreaDutyMaintain</Name>
		</AxSecurityDutyReference>
	</Duties>
</AxSecurityRole>
```

### View Role

```xml
<?xml version="1.0" encoding="utf-8"?>
<AxSecurityRole xmlns:i="http://www.w3.org/2001/XMLSchema-instance">
	<Name>MyAreaRoleView</Name>
	<Label>@LabelFile:MyAreaRoleViewLabel</Label>
	<Duties>
		<AxSecurityDutyReference>
			<Name>MyAreaDutyView</Name>
		</AxSecurityDutyReference>
	</Duties>
</AxSecurityRole>
```

### Role with Multiple Duties

```xml
<?xml version="1.0" encoding="utf-8"?>
<AxSecurityRole xmlns:i="http://www.w3.org/2001/XMLSchema-instance">
	<Name>MyAreaAdmin</Name>
	<Label>@LabelFile:MyAreaAdminLabel</Label>
	<Duties>
		<AxSecurityDutyReference>
			<Name>MyAreaDutyMaintain</Name>
		</AxSecurityDutyReference>
		<AxSecurityDutyReference>
			<Name>MyAreaSetupDutyMaintain</Name>
		</AxSecurityDutyReference>
		<AxSecurityDutyReference>
			<Name>MyAreaReportsDutyView</Name>
		</AxSecurityDutyReference>
	</Duties>
</AxSecurityRole>
```

## Visual Studio Project File (.rnrproj)

Add to the ItemGroup:

```xml
<!-- Privileges -->
<Content Include="AxSecurityPrivilege\MyAreaMaintain.xml">
  <SubType>Content</SubType>
  <Name>MyAreaMaintain</Name>
  <Link>Security Privileges\MyAreaMaintain</Link>
</Content>
<Content Include="AxSecurityPrivilege\MyAreaView.xml">
  <SubType>Content</SubType>
  <Name>MyAreaView</Name>
  <Link>Security Privileges\MyAreaView</Link>
</Content>

<!-- Duties -->
<Content Include="AxSecurityDuty\MyAreaDutyMaintain.xml">
  <SubType>Content</SubType>
  <Name>MyAreaDutyMaintain</Name>
  <Link>Security Duties\MyAreaDutyMaintain</Link>
</Content>
<Content Include="AxSecurityDuty\MyAreaDutyView.xml">
  <SubType>Content</SubType>
  <Name>MyAreaDutyView</Name>
  <Link>Security Duties\MyAreaDutyView</Link>
</Content>

<!-- Roles -->
<Content Include="AxSecurityRole\MyAreaRoleMaintain.xml">
  <SubType>Content</SubType>
  <Name>MyAreaRoleMaintain</Name>
  <Link>Security Roles\MyAreaRoleMaintain</Link>
</Content>
<Content Include="AxSecurityRole\MyAreaRoleView.xml">
  <SubType>Content</SubType>
  <Name>MyAreaRoleView</Name>
  <Link>Security Roles\MyAreaRoleView</Link>
</Content>
```

## Labels

Add to your label file:

```
MyAreaMaintainLabel=Maintain my area data
 ;Privilege for full CRUD on MyArea form
MyAreaViewLabel=View my area data
 ;Privilege for read-only access to MyArea form
MyAreaEntityMaintainLabel=Maintain my area via data entity
 ;Privilege for full CRUD on MyArea data entity
MyAreaEntityViewLabel=View my area via data entity
 ;Privilege for read-only access to MyArea data entity
MyAreaProcessRunLabel=Run my area process
 ;Privilege to execute batch job
MyAreaDutyMaintainLabel=Maintain my area
 ;Duty grouping all maintain privileges
MyAreaDutyViewLabel=View my area
 ;Duty grouping all view privileges
MyAreaRoleMaintainLabel=My area maintainer
 ;Role for users who need edit access
MyAreaRoleViewLabel=My area viewer
 ;Role for users who need read-only access
```

## Naming Conventions

| Artifact | Naming Pattern | Example |
|----------|---------------|---------|
| Maintain Privilege | `<Area>Maintain` | `MyAreaMaintain` |
| View Privilege | `<Area>View` | `MyAreaView` |
| Entity Privilege | `<Entity>Maintain/View` | `MyAreaEntityMaintain` |
| Action Privilege | `<Action>Run` | `MyAreaProcessRun` |
| Maintain Duty | `<Area>DutyMaintain` | `MyAreaDutyMaintain` |
| View Duty | `<Area>DutyView` | `MyAreaDutyView` |
| Maintain Role | `<Area>RoleMaintain` | `MyAreaRoleMaintain` |
| View Role | `<Area>RoleView` | `MyAreaRoleView` |

## Complete Security Model Example

For a functional area with a form, entity, and batch job:

### Privileges (5 total)
1. `MyAreaMaintain` - Form CRUD
2. `MyAreaView` - Form read-only
3. `MyAreaEntityMaintain` - Entity CRUD
4. `MyAreaEntityView` - Entity read-only
5. `MyAreaProcessRun` - Batch job execution

### Duties (2 total)
1. `MyAreaDutyMaintain` - Groups: MyAreaMaintain, MyAreaEntityMaintain, MyAreaProcessRun
2. `MyAreaDutyView` - Groups: MyAreaView, MyAreaEntityView

### Roles (2 total)
1. `MyAreaRoleMaintain` - Contains: MyAreaDutyMaintain
2. `MyAreaRoleView` - Contains: MyAreaDutyView

## Testing Security

1. Build, then deploy (UDE) or restart IIS (classic dev VM)
2. Go to **System administration > Security > Security roles**
3. Find your new role
4. Assign to a test user
5. Log in as test user and verify access

## Checklist

- [ ] Identify all entry points (forms, menu items, entities)
- [ ] Create Maintain and View privileges for each entry point
- [ ] Create Maintain and View duties grouping privileges
- [ ] Create Maintain and View roles grouping duties
- [ ] Add all labels to label file
- [ ] Run the encoding check on every XML file written (`tools/Test-D365Encoding.ps1 -Fix`, or the snippet above)
- [ ] Add all artifacts to .rnrproj file
- [ ] Build and test with different user roles
