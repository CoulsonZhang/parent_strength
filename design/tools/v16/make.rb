require 'xcodeproj'
p = Xcodeproj::Project.open('/tmp/r16/src/ParentStrength.xcodeproj')
p.root_object.project_dir_path = ''; p.root_object.project_root = ''
app = p.targets.find { |t| t.name == 'ParentStrength' }
t = p.new_target(:ui_test_bundle, 'WalkUI', :ios, '17.0')
g = p.main_group.new_group('WalkUI', '/Users/coulsonz/cz-parent-strength-claude/tools/v16')
t.add_file_references([g.new_file('/Users/coulsonz/cz-parent-strength-claude/tools/v16/Walk.swift')])
t.add_dependency(app)
t.build_configurations.each { |c| c.build_settings.merge!('PRODUCT_NAME'=>'WalkUI','TEST_TARGET_NAME'=>'ParentStrength','GENERATE_INFOPLIST_FILE'=>'YES','PRODUCT_BUNDLE_IDENTIFIER'=>'com.coulsonz.WalkUI','SWIFT_VERSION'=>'5.0','TARGETED_DEVICE_FAMILY'=>'1') }
p.save
s = Xcodeproj::XCScheme.new
s.add_build_target(app); s.set_launch_target(app)
s.add_test_target(t); s.add_test_target(p.targets.find { |x| x.name == 'ParentStrengthTests' })
s.save_as(p.path, 'Walk', true)
