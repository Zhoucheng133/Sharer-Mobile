import 'package:flutter/material.dart';
import '../data/config.dart';
import '../data/files.dart';
import '../data/server.dart';

const locales = [Locale('en', 'US'), Locale('zh', 'CN'), Locale('zh', 'TW')];
const languages = ['English', '简体中文', '繁體中文'];

Locale resolve(Locale? locale, Iterable<Locale> supported) {
  if (locale?.languageCode != 'zh') return locales.first;
  return locales[locale?.scriptCode == 'Hant' ||
          const {'TW', 'HK', 'MO'}.contains(locale?.countryCode)
      ? 2
      : 1];
}

extension Translation on BuildContext {
  Strings get t => Strings(locales.indexOf(Localizations.localeOf(this)));
}

class Strings {
  const Strings(this.index);
  final int index;
  String call(String en, String cn, String tw) => index == 1
      ? cn
      : index == 2
      ? tw
      : en;
  String get home => call('Sharing', '共享', '共享');
  String get files => call('Files', '文件', '檔案');
  String get settings => call('Settings', '设置', '設定');
  String get cancel => call('Cancel', '取消', '取消');
  String get save => call('Save', '保存', '儲存');
  String get refresh => call('Refresh', '刷新', '重新整理');
  String get port => call('Port', '端口', '連接埠');
  String get services => call('Services', '共享服务', '共享服務');
  String serviceName(Services mode) => switch (mode) {
    Services.web => call('Web', '网页', '網頁'),
    Services.dav => 'WebDAV',
    Services.both => call('Web + WebDAV', '网页 + WebDAV', '網頁 + WebDAV'),
  };
  String get davAtRoot => call(
    'Omit /dav from the WebDAV address',
    '省略 WebDAV 地址中的 /dav',
    '省略 WebDAV 位址中的 /dav',
  );
  String get access => call('Access', '访问权限', '存取權限');
  String get accounts => call('Accounts', '访问账号', '存取帳號');
  String get guest => call('Anyone on the network', '同一网络内的所有人', '相同網路上的所有人');
  String get readOnly => call('Read only', '只读', '唯讀');
  String get write => call('Read & write', '读写', '讀寫');
  String get force => call('Read only for everyone', '全局只读', '全部唯讀');
  String get restricted => call(
    'Stop sharing to change services, access or port.',
    '停止共享后可修改服务、权限和端口。',
    '停止共享後可修改服務、權限和連接埠。',
  );
  String get folder => call('Folder', '文件夹', '資料夾');
  String get root => call('Shared files', '共享文件', '共享檔案');
  String get copy => call('Copy', '复制', '複製');
  String get copied => call('Address copied', '地址已复制', '已複製網址');
  String get move => call('Move', '移动', '移動');
  String get rename => call('Rename', '重命名', '重新命名');
  String get delete => call('Delete', '删除', '刪除');
  String get share => call('Share', '分享', '分享');
  String get add => call('Add files', '添加文件', '加入檔案');
  String get create => call('New folder', '新建文件夹', '新增資料夾');
  String get system => call('System default', '跟随系统', '跟隨系統');
  String get language => call('Language', '语言', '語言');
  String get appearance => call('Appearance', '外观', '外觀');
  String get licenses => call('Open source licenses', '开源许可', '開源授權');
  String get about => call('About Sharer', '关于 Sharer', '關於 Sharer');
  String get username => call('Username', '用户名', '使用者名稱');
  String get password => call('Password', '密码', '密碼');
  String get start => call('Start sharing', '开始共享', '開始共享');
  String get stop => call('Stop sharing', '停止共享', '停止共享');
  String get address => call('Connection address', '访问地址', '存取網址');
  String get trust => call(
    'Use a trusted network. HTTP traffic is unencrypted.',
    '请使用可信网络，HTTP 传输未加密。',
    '請使用可信網路，HTTP 傳輸未加密。',
  );
  String get writable => call(
    'Everyone can read and write.',
    '所有人都可以读写',
    '所有人都可以读写',
  );
  String get error => call(
    'Couldn’t complete this action. Try again.',
    '操作失败，请重试。',
    '操作失敗，請重試。',
  );
  String problem(Object e) => switch (e) {
    ServerError.portBusy => call(
      'Port unavailable. Choose another in Settings.',
      '端口不可用，请在设置中更换。',
      '連接埠無法使用，請在設定中更換。',
    ),
    ServerError.unavailable => call(
      'Server did not respond. Check the port and retry.',
      '服务未响应，请检查端口后重试。',
      '服務未回應，請檢查連接埠後重試。',
    ),
    ServerError.noNetwork => call(
      'Connect to a local network and refresh.',
      '请连接局域网后刷新。',
      '請連線至區域網路後重新整理。',
    ),
    ServerError.account => call(
      'Each account needs a unique name and a password.',
      '用户名不能重复，用户名和密码均不能为空。',
      '使用者名稱不能重複，名稱和密碼均不能為空。',
    ),
    ServerError.davUsername => call(
      'WebDAV usernames cannot contain a colon.',
      'WebDAV 用户名不能含有英文冒号。',
      'WebDAV 使用者名稱不能含有英文冒號。',
    ),
    ServerError.root => call(
      'Check the folder assigned to each account.',
      '请检查账号指定的文件夹是否存在。',
      '請檢查帳號指定的資料夾是否存在。',
    ),
    FileProblem.invalid => call(
      'Enter a valid name without slashes.',
      '请输入有效名称，不能包含斜杠。',
      '請輸入有效名稱，不能包含斜線。',
    ),
    FileProblem.exists => call(
      'This name is already in use.',
      '已存在同名项目。',
      '已有同名項目。',
    ),
    FileProblem.missing => call(
      'This item is no longer available.',
      '项目不存在，请刷新。',
      '項目不存在，請重新整理。',
    ),
    FileProblem.recursive => call(
      'Choose a destination outside this folder.',
      '不能将文件夹放入自身或其子目录。',
      '不能將資料夾放入自身或其子目錄。',
    ),
    _ => error,
  };
}
