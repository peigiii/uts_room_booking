# 审批、通知与签到

管理员修改预约状态后，数据库生成关联通知；客户端通过 Realtime 更新预约和通知页面。签到和签退时间由服务器写入。

## 数据库配置

在已有 schema 和 `006_rooms_busy_today.sql` 基础上，执行 `supabase/migrations/007_booking_lifecycle.sql`。该迁移增加可空的 `notifications.booking_id`、索引和归属检查，更新状态通知与签到触发器，并将 `bookings`、`notifications` 和 `check_ins` 加入 Realtime。

迁移可以重复执行，保留现有 RLS，不回填历史通知的关联。它替代 `005_notification_copy.sql` / `RUN_009.sql` 中的通知函数；完成后不要再用旧脚本覆盖。部署记录中的执行日期为 2026-12-09，远端迁移名为 `20261209035221_booking_lifecycle`。新项目仍需自行部署。

部署后检查关联列和发布表：

```sql
select column_name, data_type
from information_schema.columns
where table_schema = 'public'
  and table_name = 'notifications'
  and column_name = 'booking_id';

select tablename
from pg_publication_tables
where pubname = 'supabase_realtime'
  and schemaname = 'public'
  and tablename in ('bookings', 'notifications', 'check_ins')
order by tablename;
```

## 客户端行为

- 新通知保留预约关联，点击后打开对应详情；旧通知没有关联时打开预约列表。
- 本地通知和预约提醒携带账号与预约标识，避免换账号后打开前一账号的预约。
- 详情和列表订阅 repository 更新，并保留 20 秒轮询作为后备。较慢的初次读取不会覆盖更新的实时结果。
- 签到、签退执行期间禁止重复提交。写入成功但后续刷新失败时，界面保留成功结果。
- 普通用户可在预约开始前 30 分钟至预约结束签到，签退不得早于签到，也不得晚于结束后 30 分钟。数据库锁定预约记录并校验这些条件。

## 本地测试

Flutter 用例 `test/booking_sync_test.dart` 和 `test/notification_navigation_test.dart` 覆盖缓存兼容、通知跳转、账号匹配、请求顺序和重复操作。

从仓库根目录安装数据库测试依赖并运行：

```powershell
npm ci --prefix tools/db-tests
node --test test/booking_lifecycle_db_test.mjs
```

PGlite 用例检查迁移重复执行、通知归属、无状态变化时不重复通知、Realtime 表成员、签到窗口、重复签退和跨账号拒绝。它使用本地身份及角色 fixture，不访问线上数据。

## 设备与双账号检查

1. 预约人提交申请并停留在详情；管理员批准后，确认原页面更新且只新增一条通知。
2. 点击通知，确认打开同一预约；重新打开、读取缓存和标记已读后关联仍有效。
3. 拒绝另一笔请求，检查备注、通知定位及二维码状态。
4. 在合法窗口内签到、签退，检查另一设备同步，并验证重复点击及窗口外操作。
5. 断网查看缓存，恢复后检查状态；取消或签到后清理不再适用的提醒。
6. 在 Android 上检查通知授权、点击、从通知启动、账号切换和提醒清理。

2026-12-09 的数据库部署检查通过了七项事务回滚用例，包括通知关联、RLS 读取、签到窗口、服务器时间和重复签退。角色模拟和本地测试不替代上述登录会话与设备检查。
