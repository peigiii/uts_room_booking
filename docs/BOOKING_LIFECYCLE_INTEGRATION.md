# 审批、通知与签到联调

更新：2026-12-09。客户端修改、隔离测试和线上数据库迁移已完成；真实双账号页面操作与 Android 真机通知验收尚未执行。

## 本次线上部署记录

- 已核对本地配置与 Supabase `uts-room-booking` 项目一致，项目状态为 `ACTIVE_HEALTHY`。
- 通过 Supabase 连接执行本地 `007_booking_lifecycle.sql`，远端迁移记录为 `20261209035221_booking_lifecycle`。部署前迁移历史为空，因此以实际表、函数和触发器结构确认前置条件，没有重跑旧 bootstrap。
- 部署后已核实 `notifications.booking_id`、删除预约后置空的外键，以及通知归属、状态通知和签到触发器。三个内部函数固定空 search_path，禁止 anon/authenticated 直接执行；现有触发器仍可调用。
- `bookings`、`notifications`、`check_ins` 均已加入 `supabase_realtime`；原有 RLS 保持开启。
- 线上 SQL 验证通过 7 项：审批生成一条关联通知、同状态更新不重复通知、普通用户能经 RLS 读取自己的关联通知、过早签到被拒绝、签到时间采用服务器时间、签退时间采用服务器时间、重复签退被拒绝。其中用户操作使用 `SET LOCAL ROLE authenticated` 和事务内身份声明，未使用真实登录会话。
- 测试在异常子事务中自动回滚；核对预约、通知、签到数量不变，临时测试房间不存在，没有保留测试业务记录。
- 部署前后安全 advisors 的告警一致：已有公开函数执行权限和未开启泄露密码保护提示。本次三个内部函数未产生新增告警。公开函数需按实际用途单独评估，未在此次迁移中批量撤权。

以上证明数据库规则和角色模拟结果，不代表真实双账号 UI、设备 Realtime 连接或 Android 系统通知已经验收。

## 已实现

- 新状态通知带结构化 `booking_id`，通知列表点击后打开对应预约。缓存和已读操作保留关联。
- 原有 `booking_status` 通知即使没有关联 ID，也提供预约列表入口；旧记录不从文案猜测关联。
- Android 本地通知及预约提醒携带预约与账号标识。只为当前账号打开目标预约，换账号后回到通知列表。历史提醒仍能识别并清理。
- 预约详情和预约列表订阅 repository 更新。管理员审批或其他设备签到后，现有页面可更新；较慢的初次读取不会覆盖较新的实时结果。
- 新增 `check_ins` 的 INSERT/UPDATE 监听；不订阅该表 DELETE，保持已有 RLS 读取策略。现有 20 秒轮询保留为后备。
- 操作执行期间不接受重复签到或被实时刷新重新启用。写入成功、后续刷新失败时保留成功状态，不把它误报为写入失败。
- 新 SQL 在服务端验证普通用户签到与签退时间窗口，使用服务端时间并锁定预约记录；管理员保留原有受信管理能力。

## 部署

使用已登录、可管理本项目的 Supabase 连接，核实已有 schema 和迁移进度后，执行：

`supabase/migrations/007_booking_lifecycle.sql`

该脚本在事务内增加可空关联列、索引、通知归属检查，更新状态通知与签到触发器，补齐 Realtime 发布表，并请求 PostgREST 刷新 schema。可以重复执行。本次没有改动已有 RLS，也没有回填历史通知的关联。

007 接续现有 schema 和 006。它替代了 005/RUN_009 中旧的通知函数；执行 007 后，不要再重跑旧通知脚本覆盖新函数。客户端读取允许缺少 `booking_id` 的旧 schema/旧缓存，但精确跳转和新的服务端检查需要部署 007。

`env.json` 只有 URL 和客户端公开密钥，Auth 健康端点只读检查返回 HTTP 200。本次 SQL 部署使用用户已连接的 Supabase 管理工具，无需把密码或 privileged key 写入应用配置。

部署后只读核查：

```sql
select column_name, data_type
from information_schema.columns
where table_schema='public' and table_name='notifications' and column_name='booking_id';

select tablename
from pg_publication_tables
where pubname='supabase_realtime' and schemaname='public'
  and tablename in ('bookings','notifications','check_ins')
order by tablename;

select tgname
from pg_trigger
where not tgisinternal and tgrelid in (
  'public.bookings'::regclass, 'public.notifications'::regclass, 'public.check_ins'::regclass
);
```

Realtime 的发布表与 SELECT/RLS 要求依据 [Supabase 官方说明](https://supabase.com/docs/guides/realtime/postgres-changes#prepare-a-table)。

## 真实环境验收

使用预约人和管理员两个现有测试账号，在可预约的校方开放时段操作。

1. 预约人提交申请，停留在详情页；管理员从 Web Admin 批准。确认原页面自动更新，通知只新增一条。
2. 点该通知，确认进入同一笔预约；退出重进、读取缓存、标记已读后仍保留关联。
3. 另建一笔请求，管理员填写原因并拒绝。确认通知定位正确，详情显示拒绝原因，且不显示签到码。
4. 在合法签到窗口内执行签到、签退，检查另一设备或重新打开的列表同步状态；连续点击不会重复提交。
5. 验证提前超过 30 分钟、预约结束后的签到，以及结束后超过 30 分钟的签退被拒绝。不要修改生产时钟或放宽时间规则来做测试。
6. 断网时能看缓存并禁止写入；恢复网络后更新状态。检查取消和已签到的预约不继续排期提醒。
7. Android 真机验证通知授权、前台点击、由通知启动、账号切换及提醒清理。这部分不能由桌面 Widget 测试代替。

## 本地验证

Flutter 的 `test/booking_sync_test.dart` 与 `test/notification_navigation_test.dart` 覆盖关联缓存兼容、直接跳转、旧通知入口、账号匹配、实时更新与慢请求顺序、重复操作，以及写入成功但刷新失败。

SQL 在临时依赖目录下用 PGlite 的实际 PostgreSQL 执行，不访问线上数据：

```powershell
npm install --prefix tmp/db-validation --no-save --package-lock=false @electric-sql/pglite
node --test test/booking_lifecycle_db_test.mjs
```

SQL 测试使用最小 schema、身份函数与角色 fixture，验证迁移可重复执行、通知关联与收件人匹配、无状态变化不重复通知、Realtime 表成员、签到窗口、重复签退和跨账号拒绝。它不替代对线上完整 RLS、原始迁移和实际登录会话的检查。


## 2026-12-10 coverage correction

Applied `20261210083142_verified_timetable_guard.sql` to project `ukjcdxbtihslzlmbqjqc`. Verified the live snapshot now covers 2026-12-07 through 2026-12-13. Transactional rollback checks confirmed that extending validity beyond the export week and inserting an uncovered booking are rejected; verification inserted no persistent booking.

Cross-timezone regression: the complete 162-test Flutter suite passed under `TZ=America/New_York`, `TZ=UTC`, and `TZ=Asia/Kuala_Lumpur`. Campus-time fixtures now use explicit UTC+08:00 instants, and report date rendering no longer calls timezone-package device-local conversion.
