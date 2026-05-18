#!/usr/bin/env ruby
# Idempotently adds the "ScheduleWidget" WidgetKit app-extension target to
# Runner.xcodeproj, wires the App Group entitlement onto both Runner and the
# widget, and embeds the .appex into Runner.
#
# Run from the ios/ directory:  ruby scripts/add_widget_target.rb
# Safe to run repeatedly — it bails out if the target already exists.
#
# Requires the `xcodeproj` gem:  gem install xcodeproj

require 'xcodeproj'

PROJECT      = 'Runner.xcodeproj'
WIDGET_NAME  = 'ScheduleWidget'
APP_GROUP    = 'group.ua.edu.ztu.ztuschedule'
WIDGET_BID   = 'ua.edu.ztu.ztuschedule.ScheduleWidget'
DEPLOY_TGT   = '14.0' # WidgetKit minimum

project = Xcodeproj::Project.open(PROJECT)
runner  = project.targets.find { |t| t.name == 'Runner' }
raise 'Runner target not found' unless runner

if project.targets.any? { |t| t.name == WIDGET_NAME }
  puts "[=] #{WIDGET_NAME} target already present — nothing to do."
  exit 0
end

# --- create the app-extension target ----------------------------------------
widget = project.new_target(:app_extension, WIDGET_NAME, :ios, DEPLOY_TGT)

# Source file (already on disk at ios/ScheduleWidget/ScheduleWidget.swift)
group = project.main_group.find_subpath(WIDGET_NAME, true)
group.set_source_tree('SOURCE_ROOT')
group.set_path(WIDGET_NAME)

# Paths are relative to the group, whose own path is already WIDGET_NAME,
# so reference just the file names (no WIDGET_NAME/ prefix — that doubled
# the path and broke the build).
swift_ref = group.new_reference("#{WIDGET_NAME}.swift")
group.new_reference('Info.plist')
group.new_reference("#{WIDGET_NAME}.entitlements")

# Reset the compile-sources phase to exactly our one swift file
widget.source_build_phase.clear
widget.add_file_references([swift_ref])

# --- widget build settings --------------------------------------------------
widget.build_configurations.each do |cfg|
  bs = cfg.build_settings
  bs['PRODUCT_BUNDLE_IDENTIFIER']     = WIDGET_BID
  bs['PRODUCT_NAME']                  = '$(TARGET_NAME)'
  bs['INFOPLIST_FILE']                = "#{WIDGET_NAME}/Info.plist"
  bs['CODE_SIGN_ENTITLEMENTS']        = "#{WIDGET_NAME}/#{WIDGET_NAME}.entitlements"
  bs['CODE_SIGN_STYLE']               = 'Automatic'
  bs['SWIFT_VERSION']                 = '5.0'
  bs['IPHONEOS_DEPLOYMENT_TARGET']    = DEPLOY_TGT
  bs['TARGETED_DEVICE_FAMILY']        = '1,2'
  bs['SKIP_INSTALL']                  = 'YES'
  bs['GENERATE_INFOPLIST_FILE']       = 'NO'
  bs['MARKETING_VERSION']             = '1.0.0'
  bs['CURRENT_PROJECT_VERSION']       = '1'
  bs['CLANG_ENABLE_MODULES']          = 'YES'
  bs['SWIFT_EMIT_LOC_STRINGS']        = 'YES'
  bs['LD_RUNPATH_SEARCH_PATHS']       = ['$(inherited)', '@executable_path/Frameworks',
                                         '@executable_path/../../Frameworks']
end

# --- App Group entitlement on Runner ---------------------------------------
runner.build_configurations.each do |cfg|
  cfg.build_settings['CODE_SIGN_ENTITLEMENTS'] = 'Runner/Runner.entitlements'
end

# --- embed the .appex into Runner ------------------------------------------
embed = runner.build_phases.find do |p|
  p.is_a?(Xcodeproj::Project::Object::PBXCopyFilesBuildPhase) &&
    p.symbol_dst_subfolder_spec == :plug_ins
end
unless embed
  embed = runner.new_copy_files_build_phase('Embed App Extensions')
  embed.symbol_dst_subfolder_spec = :plug_ins
end
bf = embed.add_file_reference(widget.product_reference)
bf.settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }

# Build order: Runner depends on the widget
runner.add_dependency(widget)

# --- break the "Cycle inside Runner" -----------------------------------------
# The .appex copy must run BEFORE Flutter's "Thin Binary" script phase,
# otherwise xcodebuild reports a dependency cycle.
thin = runner.build_phases.find do |p|
  p.is_a?(Xcodeproj::Project::Object::PBXShellScriptBuildPhase) && p.name == 'Thin Binary'
end
if thin
  runner.build_phases.delete(embed)
  runner.build_phases.insert(runner.build_phases.index(thin), embed)
end

# --- Xcode 16: user script sandboxing breaks Flutter/CocoaPods scripts --------
def kill_sandbox(cfgs)
  cfgs.each { |c| c.build_settings['ENABLE_USER_SCRIPT_SANDBOXING'] = 'NO' }
end
kill_sandbox(project.build_configurations)
project.targets.each { |t| kill_sandbox(t.build_configurations) }

project.save
puts "[+] Added #{WIDGET_NAME} target, App Group #{APP_GROUP}, embedded .appex into Runner."
