// This file suppresses desktop plugin warnings for web development
// These are just warnings, not errors - app will still work fine!

// For file_picker web implementation
import 'package:file_picker/file_picker.dart';

// This ensures the web implementation is properly loaded
class WebFilePickerFix {
  static void initialize() {
    // This just ensures the web implementation is registered
    FilePicker.platform;
  }
}