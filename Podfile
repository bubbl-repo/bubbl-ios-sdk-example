# Uncomment the next line to define a global platform for your project
# platform :ios, '9.0'
source 'https://cdn.cocoapods.org/'
platform :ios, '15.0'
use_frameworks! :linkage => :static   # ← static linkage
inhibit_all_warnings!

target 'Bubbl App' do
  # Comment the next line if you don't want to use dynamic frameworks
  # use_frameworks!
  pod 'BubblSDK', :git => 'https://github.com/bubbl-repo/bubbl-ios-sdk.git', :tag => '2.1.6'

  #Firebase dependencies
  pod 'FirebaseCore', :modular_headers => true
  pod 'Firebase/Messaging', :modular_headers => true

  # Pods for Bubbl Internal

end

post_install do |installer|
  # 1️⃣ Disable the macOS 14+ script sandbox
  require 'find'
  Find.find('Pods/Target Support Files') do |path|
    next unless path.end_with?('.sh')
    system('xattr', '-d', 'com.apple.quarantine', path) rescue nil
    system('xattr', '-d', 'com.apple.provenance', path) rescue nil
    system('chmod', '+x', path)
  end

end
