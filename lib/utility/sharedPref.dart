import 'package:get_storage/get_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class sharedPref
{
  static SharedPreferences? prefs;

  Future<void> init() async {
    prefs = await SharedPreferences.getInstance();
  }

  static String drawer_open_close = "drawer_open_close";
  static String stringListKey = "string_list_key";

  static String getStringPref(String keyName)
  {
    String value="";
    GetStorage getStorage=GetStorage();
    value = getStorage.read(keyName) ?? "";
    return value;
  }

  static int getIntegerPref(String keyName)
  {
    int value;
    GetStorage getStorage=GetStorage();
    value = getStorage.read(keyName) ?? 0;
    return value;
  }

  static void saveStringPref(String keyName,String value)
  {
    GetStorage getStorage=GetStorage();
    getStorage.write(keyName,value);
  }

  static void saveIntegerPref(String keyName,int value)
  {
    GetStorage getStorage=GetStorage();
    getStorage.write(keyName,value);
  }

  static double getDoublePref(String keyName)
  {
    double value;
    GetStorage getStorage=GetStorage();
    value = getStorage.read(keyName) ?? 0.0;
    return value;
  }

  static void saveDoublePref(String keyName,double value)
  {
    GetStorage getStorage=GetStorage();
    getStorage.write(keyName,value);
  }

  static bool getBoolPref(String keyName)
  {
    bool value;
    GetStorage getStorage=GetStorage();
    value = getStorage.read(keyName) ?? false;
    return value;
  }

  static void saveBoolPref(String keyName,bool value)
  {
    GetStorage getStorage=GetStorage();
    getStorage.write(keyName,value);
  }

  static List<String> getStringListPref(String keyName) {
    List<String> value = [];
    List<dynamic> jsonList = GetStorage().read(keyName);
    value = jsonList.cast<String>().toList();
    return value;
  }

  static void saveStringListPref(String keyName, List<String> value) {
    GetStorage getStorage = GetStorage();
    getStorage.write(keyName, value);
  }
  static bool containKey(String keyName)
  {
    bool value;
    GetStorage getStorage=GetStorage();
    getStorage.read(keyName) == null ? value = false : value = true;
    return value;
  }
/*  Future<bool> removeAll() async {
    final prefs = await SharedPreferences.getInstance();
    return await prefs.clear();
  }*/
  static void removeAll()
  {
    //Remove all shared pref
    GetStorage getStorage=GetStorage();
    getStorage.erase();
  }
  static void removeSingleValue(String keyName)
  {
    //Remove single shared pref value
    GetStorage getStorage=GetStorage();
    getStorage.remove(keyName);

  }
}