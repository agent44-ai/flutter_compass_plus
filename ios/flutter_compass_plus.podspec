#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
#
Pod::Spec.new do |s|
  s.name             = 'flutter_compass_plus'
  s.version          = '1.0.1'
  s.summary          = 'A Flutter compass. The heading varies from 0-360, 0 being north.'
  s.description      = <<-DESC
A maintained fork of flutter_compass. The heading varies from 0-360, 0 being north.
                       DESC
  s.homepage         = 'https://github.com/agent44-ai/flutter_compass_plus'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'agent44' => 'https://agent44.ai' }
  s.source           = { :path => '.' }
  s.source_files     = 'flutter_compass_plus/Sources/flutter_compass_plus/**/*.swift'
  s.resource_bundles = { 'flutter_compass_plus_privacy' => ['flutter_compass_plus/Sources/flutter_compass_plus/PrivacyInfo.xcprivacy'] }
  s.dependency 'Flutter'
  s.platform         = :ios, '13.0'
  s.frameworks       = 'CoreLocation', 'CoreMotion'

  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.0'
end
