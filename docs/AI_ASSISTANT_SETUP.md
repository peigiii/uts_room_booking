# 免费课室预约助手：使用与配置

## 当前可用功能

Home 的 **Ask the room assistant**，或 Rooms 右上角的星星按钮，可以进入助手。

默认是 **Basic mode**，不调用任何模型 API。可以识别常见的中英文日期、时间、人数和设备表达，补问缺少的资料，并实时查询现有 Supabase 课室数据库。复杂表达可以通过 **Edit details** 填写。

输入示例：

- `明天下午2点到4点，8个人，要投影仪`
- `Tomorrow 14:00-16:00, 8 people, projector`
- `明天8个人，需要白板`，然后回复 `下午2点到4点`
- 查询后回复 `改成10个人` 或 `不要投影仪`

选择课室会预填已有的预约表。用途未提供时需要补填。点击 **Submit request** 才创建申请；申请仍需管理员审核。所有空闲结果基于数据库中的预约和维护记录，学校课表若未录入，不会自动出现在空闲判断中。

## 费用边界

- 不开通 Google Cloud Billing，不绑定付款方式，不充值，不使用需要绑定卡的试用。
- Gemini 项目必须显示 **Free**，并且没有关联计费账户。免费额度不足时停止请求，切换基本模式。
- Supabase 也必须保持 Free；如果账户页面要求升级才能继续，则保留基本模式，不升级。
- 代码不包含支付、自动充值或付费模型切换功能。
- `GEMINI_FREE_TIER_CONFIRMED=true` 只是项目拥有者对账号状态的确认，代码无法仅凭 API key 检查 Google 计费账户。不要对关联了计费账户的项目设置这个值。
- 免费政策可能变化，因此不能承诺无限额度或永久可用。

## 启用真实 AI（只需要一次配置）

1. 在 [Google AI Studio](https://aistudio.google.com/) 使用自己的 Google 账户创建免费的 API key。确认项目为 Free 且未关联 Billing。不要点击 **Set up billing**。如果流程要求付款方式，停止该流程。
2. 在现有 Supabase Free 项目的 **Edge Functions → Secrets** 中保存：
   - `GEMINI_API_KEY`：上一步的 key。
   - `GEMINI_FREE_TIER_CONFIRMED`：`true`，仅在完成免费条件检查后设置。
3. 部署仓库里的 `supabase/functions/room-assistant/`。函数名必须是 **room-assistant**。Dashboard 编辑器中分别添加 `index.ts` 与 `handler.ts`，内容与仓库一致；不要部署测试文件。也可以使用 Supabase CLI 部署这个目录。
4. JWT 网关检查配置见 `supabase/config.toml`：`verify_jwt = false`。函数内部仍会将用户的 Bearer token 交给 Supabase Auth `/user` 验证，并查询当前用户是否 active。没有有效登录或账号停用时不会调用 Gemini。
5. 函数使用平台自带的 `SUPABASE_URL` 和 `SUPABASE_ANON_KEY`；不需要 service-role key。Gemini key 只保存在后端，不能加进 `env.json`、Dart 源码或 APK。
6. 运行启用 AI 的 app：

   ```powershell
   flutter run --dart-define-from-file=env.json --dart-define=ROOM_AI_ENABLED=true
   ```

   或构建启用 AI 的 APK：

   ```powershell
   flutter build apk --release --dart-define-from-file=env.json --dart-define=ROOM_AI_ENABLED=true
   ```

7. 登录 app 后发一条需求。只有成功收到真实模型的有效结果，页面才会显示 **AI mode**。部署、密钥、网络或额度存在问题时，会明确显示 **Basic mode**，并继续使用本地识别与条件编辑。新对话会重新尝试连接 AI。

默认未启用 AI 的 APK 不会因为后来配置了 secret 就自动变成 AI 模式，需要用上面的开关重新构建。回到纯基本模式时，省略 `ROOM_AI_ENABLED=true`，或显式设为 `false`。

本次交付的 `output/assistant/UTS-SmartRoom-assistant.apk` 使用了 `ROOM_AI_ENABLED=true`，已包含后端接口调用，因此完成后端配置后可以直接使用。后端尚未配置时会明确回到 Basic mode，不会调用 Gemini。普通默认构建仍保持 AI 关闭。

## 后端行为

- 固定使用 `gemini-3.5-flash-lite`，没有模型自动升级或其他供应商回退。
- 一次请求只发送当前需求、最新一条消息和最近最多 4 条用户消息（每条最多 600 字符），用于理解“下午”“改成 10 人”等后续回复。不会读取或发送其他用户的预约、姓名、学号。对话只保留在当前页面的内存中。
- 只提取结构化条件，不允许模型执行 SQL、创建预约或批准申请。
- 对日期、整数范围、设备名称、JSON 格式和输出长度做验证。
- 单条消息最多 1000 字符；后端额外限制请求体为 16000 字节。
- 每个函数实例对单个用户限制每分钟 6 次、每天 30 次。这个内存限流属于尽力保护，实例重启/扩容会重置，不是项目级硬额度。Google 的项目额度仍然生效；零费用依赖不关联计费账户。
- 模型请求有超时，无自动重试，不记录原始对话或 secret。
- 免费 Gemini 的输入/输出可能用于 Google 产品改进，不要输入个人敏感资料。

## 验证命令

```powershell
flutter analyze
flutter test
node --experimental-strip-types --test supabase/functions/room-assistant/handler.test.mjs
npx --yes deno check supabase/functions/room-assistant/index.ts
```

自动测试中的云端回复使用受控替身，不代表真实 Gemini 已联通。正式 AI 联调还需完成上面的账号和部署配置。

## Presentation 检查

1. 提前登录，确认网络和测试课室记录。
2. 查询明天 14:00–16:00、8 人、投影仪。
3. 修改人数，观察推荐随之刷新。
4. 只说日期和人数，展示时间追问。
5. 选择房间，核对预填信息，补充用途并提交。
6. 在 My Bookings 查看 Pending 申请。
7. 不使用真实 AI 时，应介绍为“基本预约助手”，不要把本地规则模式称为已接通的大语言模型。

## 官方参考

- [Gemini 价格与免费层](https://ai.google.dev/gemini-api/docs/pricing)
- [Gemini 计费说明](https://ai.google.dev/gemini-api/docs/billing)
- [Gemini 限流说明](https://ai.google.dev/gemini-api/docs/rate-limits)
- [Gemini 结构化输出](https://ai.google.dev/gemini-api/docs/structured-output)
- [Supabase Edge Functions 身份验证](https://supabase.com/docs/guides/functions/auth)
