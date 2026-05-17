#!/usr/bin/env python3
"""Generate a valid Xcode 26 project (.xcodeproj) using PBXFileSystemSynchronizedRootGroup."""
import hashlib
import os

SRC_ROOT = "gym-helper"
PROJ_NAME = "gym-helper"
BUNDLE_ID = "com.gymhelper.app"
DEPLOY_TARGET = "17.0"

def uid(key):
    h = hashlib.md5(key.encode("utf-8")).digest()
    return h[:12].hex().upper()

project_uid = uid("PBXProject")
main_group_uid = uid("MainGroup")
products_group_uid = uid("ProductsGroup")
sync_group_uid = uid("SyncGroup")
target_uid = uid("NativeTarget")
app_product_uid = uid("AppProduct")
sources_phase_uid = uid("SourcesPhase")
frameworks_phase_uid = uid("FrameworksPhase")
resources_phase_uid = uid("ResourcesPhase")
proj_config_list = uid("ProjConfigList")
target_config_list = uid("TargetConfigList")
proj_debug_uid = uid("ProjDebug")
proj_release_uid = uid("ProjRelease")
targ_debug_uid = uid("TargDebug")
targ_release_uid = uid("TargRelease")

L = []
L.append("// !$*UTF8*$!")
L.append("{")
L.append("\tarchiveVersion = 1;")
L.append("\tclasses = {")
L.append("\t};")
L.append("\tobjectVersion = 77;")
L.append("\tobjects = {")

# PBXFileReference
L.append("")
L.append("\t/* Begin PBXFileReference section */")
L.append(f"\t\t{app_product_uid} /* {PROJ_NAME}.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = {PROJ_NAME}.app; sourceTree = BUILT_PRODUCTS_DIR; }};")
L.append("\t/* End PBXFileReference section */")

# PBXFileSystemSynchronizedRootGroup
L.append("")
L.append("\t/* Begin PBXFileSystemSynchronizedRootGroup section */")
L.append(f"\t\t{sync_group_uid} /* {SRC_ROOT} */ = {{isa = PBXFileSystemSynchronizedRootGroup; path = {SRC_ROOT}; sourceTree = \"<group>\"; }};")
L.append("\t/* End PBXFileSystemSynchronizedRootGroup section */")

# PBXFrameworksBuildPhase
L.append("")
L.append("\t/* Begin PBXFrameworksBuildPhase section */")
L.append(f"\t\t{frameworks_phase_uid} /* Frameworks */ = {{isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0; }};")
L.append("\t/* End PBXFrameworksBuildPhase section */")

# PBXGroup
L.append("")
L.append("\t/* Begin PBXGroup section */")
L.append(f"\t\t{main_group_uid} = {{")
L.append(f"\t\t\tisa = PBXGroup;")
L.append(f"\t\t\tchildren = (")
L.append(f"\t\t\t\t{sync_group_uid} /* {SRC_ROOT} */,")
L.append(f"\t\t\t\t{products_group_uid} /* Products */,")
L.append(f"\t\t\t);")
L.append(f"\t\t\tsourceTree = \"<group>\";")
L.append(f"\t\t}};")
L.append(f"\t\t{products_group_uid} = {{")
L.append(f"\t\t\tisa = PBXGroup;")
L.append(f"\t\t\tchildren = (")
L.append(f"\t\t\t\t{app_product_uid} /* {PROJ_NAME}.app */,")
L.append(f"\t\t\t);")
L.append(f"\t\t\tname = Products;")
L.append(f"\t\t\tsourceTree = \"<group>\";")
L.append(f"\t\t}};")
L.append("\t/* End PBXGroup section */")

# PBXNativeTarget
L.append("")
L.append("\t/* Begin PBXNativeTarget section */")
L.append(f"\t\t{target_uid} /* {PROJ_NAME} */ = {{")
L.append(f"\t\t\tisa = PBXNativeTarget;")
L.append(f"\t\t\tbuildConfigurationList = {target_config_list} /* Build configuration list for PBXNativeTarget \"{PROJ_NAME}\" */;")
L.append(f"\t\t\tbuildPhases = (")
L.append(f"\t\t\t\t{sources_phase_uid} /* Sources */,")
L.append(f"\t\t\t\t{frameworks_phase_uid} /* Frameworks */,")
L.append(f"\t\t\t\t{resources_phase_uid} /* Resources */,")
L.append(f"\t\t\t);")
L.append(f"\t\t\tbuildRules = (")
L.append(f"\t\t\t);")
L.append(f"\t\t\tdependencies = (")
L.append(f"\t\t\t);")
L.append(f"\t\t\tfileSystemSynchronizedGroups = (")
L.append(f"\t\t\t\t{sync_group_uid} /* {SRC_ROOT} */,")
L.append(f"\t\t\t);")
L.append(f"\t\t\tname = {PROJ_NAME};")
L.append(f"\t\t\tpackageProductDependencies = (")
L.append(f"\t\t\t);")
L.append(f"\t\t\tproductName = {PROJ_NAME};")
L.append(f"\t\t\tproductReference = {app_product_uid} /* {PROJ_NAME}.app */;")
L.append(f"\t\t\tproductType = \"com.apple.product-type.application\";")
L.append(f"\t\t}};")
L.append("\t/* End PBXNativeTarget section */")

# PBXProject
L.append("")
L.append("\t/* Begin PBXProject section */")
L.append(f"\t\t{project_uid} /* Project object */ = {{")
L.append(f"\t\t\tisa = PBXProject;")
L.append(f"\t\t\tattributes = {{")
L.append(f"\t\t\t\tBuildIndependentTargetsInParallel = 1;")
L.append(f"\t\t\t\tLastSwiftUpdateCheck = 2606;")
L.append(f"\t\t\t\tLastUpgradeCheck = 2606;")
L.append(f"\t\t\t\tTargetAttributes = {{")
L.append(f"\t\t\t\t\t{target_uid} = {{")
L.append(f"\t\t\t\t\t\tCreatedOnToolsVersion = 26.6;")
L.append(f"\t\t\t\t\t\tDevelopmentTeam = \"\";")
L.append(f"\t\t\t\t\t\tSystemCapabilities = {{")
L.append(f"\t\t\t\t\t\t\tcom.apple.HealthKit = {{")
L.append(f"\t\t\t\t\t\t\t\tenabled = 1;")
L.append(f"\t\t\t\t\t\t\t}};")
L.append(f"\t\t\t\t\t\t}};")
L.append(f"\t\t\t\t\t}};")
L.append(f"\t\t\t\t}};")
L.append(f"\t\t\t}};")
L.append(f"\t\t\tbuildConfigurationList = {proj_config_list} /* Build configuration list for PBXProject \"{PROJ_NAME}\" */;")
L.append(f"\t\t\tcompatibilityVersion = \"Xcode 15.0\";")
L.append(f"\t\t\tdevelopmentRegion = en;")
L.append(f"\t\t\thasScannedForEncodings = 0;")
L.append(f"\t\t\tknownRegions = (")
L.append(f"\t\t\t\ten,")
L.append(f"\t\t\t\t\"zh-Hans\",")
L.append(f"\t\t\t\tBase,")
L.append(f"\t\t\t);")
L.append(f"\t\t\tmainGroup = {main_group_uid};")
L.append(f"\t\t\tproductRefGroup = {products_group_uid} /* Products */;")
L.append(f"\t\t\tprojectDirPath = \"\";")
L.append(f"\t\t\tprojectRoot = \"\";")
L.append(f"\t\t\ttargets = (")
L.append(f"\t\t\t\t{target_uid} /* {PROJ_NAME} */,")
L.append(f"\t\t\t);")
L.append(f"\t\t}};")
L.append("\t/* End PBXProject section */")

# PBXResourcesBuildPhase
L.append("")
L.append("\t/* Begin PBXResourcesBuildPhase section */")
L.append(f"\t\t{resources_phase_uid} /* Resources */ = {{isa = PBXResourcesBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0; }};")
L.append("\t/* End PBXResourcesBuildPhase section */")

# PBXSourcesBuildPhase
L.append("")
L.append("\t/* Begin PBXSourcesBuildPhase section */")
L.append(f"\t\t{sources_phase_uid} /* Sources */ = {{isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0; }};")
L.append("\t/* End PBXSourcesBuildPhase section */")

common_proj = [
    ("ALWAYS_SEARCH_USER_PATHS", "NO"),
    ("CLANG_ANALYZER_NONNULL", "YES"),
    ("CLANG_ANALYZER_NUMBER_OBJECT_CONVERSION", "YES_AGGRESSIVE"),
    ("CLANG_CXX_LANGUAGE_STANDARD", "\"gnu++20\""),
    ("CLANG_ENABLE_MODULES", "YES"),
    ("CLANG_ENABLE_OBJC_ARC", "YES"),
    ("CLANG_ENABLE_OBJC_WEAK", "YES"),
    ("CLANG_WARN_BOOL_CONVERSION", "YES"),
    ("CLANG_WARN_COMMA", "YES"),
    ("CLANG_WARN_CONSTANT_CONVERSION", "YES"),
    ("CLANG_WARN_DEPRECATED_OBJC_IMPLEMENTATIONS", "YES"),
    ("CLANG_WARN_DIRECT_OBJC_ISA_USAGE", "YES_ERROR"),
    ("CLANG_WARN_DOCUMENTATION_COMMENTS", "YES"),
    ("CLANG_WARN_EMPTY_BODY", "YES"),
    ("CLANG_WARN_ENUM_CONVERSION", "YES"),
    ("CLANG_WARN_INFINITE_RECURSION", "YES"),
    ("CLANG_WARN_INT_CONVERSION", "YES"),
    ("CLANG_WARN_NON_LITERAL_NULL_CONVERSION", "YES"),
    ("CLANG_WARN_OBJC_IMPLICIT_RETAIN_SELF", "YES"),
    ("CLANG_WARN_OBJC_LITERAL_CONVERSION", "YES"),
    ("CLANG_WARN_OBJC_ROOT_CLASS", "YES_ERROR"),
    ("CLANG_WARN_QUOTED_INCLUDE_IN_FRAMEWORK_HEADER", "YES"),
    ("CLANG_WARN_RANGE_LOOP_ANALYSIS", "YES"),
    ("CLANG_WARN_STRICT_PROTOTYPES", "YES"),
    ("CLANG_WARN_SUSPICIOUS_MOVE", "YES"),
    ("CLANG_WARN_UNGUARDED_AVAILABILITY", "YES_AGGRESSIVE"),
    ("CLANG_WARN_UNREACHABLE_CODE", "YES"),
    ("CLANG_WARN__DUPLICATE_METHOD_MATCH", "YES"),
    ("COPY_PHASE_STRIP", "NO"),
    ("ENABLE_STRICT_OBJC_MSGSEND", "YES"),
    ("GCC_C_LANGUAGE_STANDARD", "gnu17"),
    ("GCC_NO_COMMON_BLOCKS", "YES"),
    ("GCC_WARN_64_TO_32_BIT_CONVERSION", "YES"),
    ("GCC_WARN_ABOUT_RETURN_TYPE", "YES_ERROR"),
    ("GCC_WARN_UNDECLARED_SELECTOR", "YES"),
    ("GCC_WARN_UNINITIALIZED_AUTOS", "YES_AGGRESSIVE"),
    ("GCC_WARN_UNUSED_FUNCTION", "YES"),
    ("GCC_WARN_UNUSED_VARIABLE", "YES"),
    ("IPHONEOS_DEPLOYMENT_TARGET", DEPLOY_TARGET),
    ("MTL_FAST_MATH", "YES"),
    ("SDKROOT", "iphoneos"),
    ("SWIFT_VERSION", "5.0"),
    ("TARGETED_DEVICE_FAMILY", "\"1,2\""),
]

def emit_config(u, name, is_target, debug):
    L.append(f"\t\t{u} /* {name} */ = {{")
    L.append(f"\t\t\tisa = XCBuildConfiguration;")
    L.append(f"\t\t\tbuildSettings = {{")
    if not is_target:
        for k, v in common_proj:
            if k == "IPHONEOS_DEPLOYMENT_TARGET":
                L.append(f"\t\t\t\t{k} = {DEPLOY_TARGET};")
                continue
            L.append(f"\t\t\t\t{k} = {v};")
        L.append(f"\t\t\t\tDEBUG_INFORMATION_FORMAT = \"{'dwarf' if debug else 'dwarf with dsym'}\";")
        L.append(f"\t\t\t\tGCC_OPTIMIZATION_LEVEL = \"{'0' if debug else 's'}\";")
        L.append(f"\t\t\t\tONLY_ACTIVE_ARCH = {'YES' if debug else 'NO'};")
        if debug:
            L.append(f"\t\t\t\tENABLE_TESTABILITY = YES;")
            L.append(f"\t\t\t\tGCC_PREPROCESSOR_DEFINITIONS = (\"DEBUG=1\",);")
            L.append(f"\t\t\t\tSWIFT_ACTIVE_COMPILATION_CONDITIONS = DEBUG;")
            L.append(f"\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = \"-Onone\";")
            L.append(f"\t\t\t\tMTL_ENABLE_DEBUG_INFO = INCLUDE_SOURCE;")
            L.append(f"\t\t\t\tLD_RUNPATH_SEARCH_PATHS = (\"$(inherited)\", \"@executable_path/Frameworks\",);")
        else:
            L.append(f"\t\t\t\tMTL_ENABLE_DEBUG_INFO = NO;")
            L.append(f"\t\t\t\tLD_RUNPATH_SEARCH_PATHS = (\"$(inherited)\", \"@executable_path/Frameworks\",);")
    else:
        L.append(f"\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;")
        L.append(f"\t\t\t\tASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;")
        L.append(f"\t\t\t\tCODE_SIGN_ENTITLEMENTS = \"Config/gym-helper.entitlements\";")
        L.append(f"\t\t\t\tCODE_SIGN_STYLE = Automatic;")
        L.append(f"\t\t\t\tCOMBINE_HIDPI_IMAGES = NO;")
        L.append(f"\t\t\t\tCURRENT_PROJECT_VERSION = 1;")
        L.append(f"\t\t\t\tENABLE_PREVIEWS = YES;")
        L.append(f"\t\t\t\tGENERATE_INFOPLIST_FILE = NO;")
        L.append(f"\t\t\t\tINFOPLIST_FILE = \"Config/Info.plist\";")
        L.append(f"\t\t\t\tINFOPLIST_KEY_UIApplicationSupportsIndirectInputEvents = YES;")
        L.append(f"\t\t\t\tLD_RUNPATH_SEARCH_PATHS = (\"$(inherited)\", \"@executable_path/Frameworks\",);")
        L.append(f"\t\t\t\tMARKETING_VERSION = 1.0;")
        L.append(f"\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = {BUNDLE_ID};")
        L.append(f"\t\t\t\tPRODUCT_NAME = \"$(TARGET_NAME)\";")
        L.append(f"\t\t\t\tSWIFT_EMIT_LOC_STRINGS = YES;")
        L.append(f"\t\t\t\tTARGETED_DEVICE_FAMILY = \"1,2\";")
        if debug:
            L.append(f"\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = \"-Onone\";")
    L.append(f"\t\t\t}};")
    L.append(f"\t\t\tname = {name};")
    L.append(f"\t\t}};")

emit_config(proj_debug_uid, "Debug", False, True)
emit_config(proj_release_uid, "Release", False, False)
emit_config(targ_debug_uid, "Debug", True, True)
emit_config(targ_release_uid, "Release", True, False)

L.append("")
L.append("\t/* Begin XCConfigurationList section */")
L.append(f"\t\t{proj_config_list} /* Build configuration list for PBXProject \"{PROJ_NAME}\" */ = {{")
L.append(f"\t\t\tisa = XCConfigurationList;")
L.append(f"\t\t\tbuildConfigurations = (")
L.append(f"\t\t\t\t{proj_debug_uid} /* Debug */,")
L.append(f"\t\t\t\t{proj_release_uid} /* Release */,")
L.append(f"\t\t\t);")
L.append(f"\t\t\tdefaultConfigurationIsVisible = 0;")
L.append(f"\t\t\tdefaultConfigurationName = Release;")
L.append(f"\t\t}};")
L.append(f"\t\t{target_config_list} /* Build configuration list for PBXNativeTarget \"{PROJ_NAME}\" */ = {{")
L.append(f"\t\t\tisa = XCConfigurationList;")
L.append(f"\t\t\tbuildConfigurations = (")
L.append(f"\t\t\t\t{targ_debug_uid} /* Debug */,")
L.append(f"\t\t\t\t{targ_release_uid} /* Release */,")
L.append(f"\t\t\t);")
L.append(f"\t\t\tdefaultConfigurationIsVisible = 0;")
L.append(f"\t\t\tdefaultConfigurationName = Release;")
L.append(f"\t\t}};")
L.append("\t/* End XCConfigurationList section */")

L.append("\t};")
L.append(f"\trootObject = {project_uid} /* Project object */;")
L.append("}")

out_dir = os.path.join(os.path.dirname(__file__), f"{PROJ_NAME}.xcodeproj")
os.makedirs(out_dir, exist_ok=True)
out_path = os.path.join(out_dir, "project.pbxproj")
with open(out_path, "w", encoding="utf-8") as f:
    f.write("\n".join(L) + "\n")
print("Wrote", out_path)
