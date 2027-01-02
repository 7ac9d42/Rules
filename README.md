# Rules

基于 [Lanlan13-14/Rules](https://github.com/Lanlan13-14/Rules) 的自用分支，维护 Mihomo 配置。分流规则与规则集数据独立维护在 [7ac9d42/Rules-Data](https://github.com/7ac9d42/Rules-Data) 的 `main` 分支；两仓库相互独立，不使用 Git submodule 或链接。配置中的规则 provider 直接指向 Rules-Data `main` 的 `mihomo/` 产物（`https://raw.githubusercontent.com/7ac9d42/Rules-Data/main/mihomo/...`），本仓库不保存规则集，规则来源、构建与维护说明见 Rules-Data 仓库。不接受需求类 issue，欢迎问题反馈和讨论。

## 配置与维护

| 文件 | 用途 |
|---|---|
| [configfull_new.yaml](configfull_new.yaml) | 兼容版三机场：机场名称1、3、4，120 个组 |
| [configfull_new_4.yaml](configfull_new_4.yaml) | 兼容版四机场：增加机场名称2家宽，160 个组 |
| [configfull_v2.yaml](configfull_v2.yaml) | 新版试用三机场：CF／TG 双探针，61 个组，无 rematch |
| [configfull_v2_4.yaml](configfull_v2_4.yaml) | 新版试用四机场：CF／TG 双探针，72 个组，无 rematch |

每次导入一份完整配置，无需拼接。新旧配置均以官方 **Mihomo v1.19.30** 为兼容基线。新版独立试用，不替换旧下载地址、维护源或生成命令；所有版本共用 Rules-Data 发布的规则集，由 Rules-Data 每日更新。

兼容版维护源为 [common.yaml](config-source/common.yaml) 和两个模型文件 [three-airports.yaml](config-source/three-airports.yaml)、[four-airports.yaml](config-source/four-airports.yaml)。共同源维护设备设置、机场订阅、地区识别、准入、探针、业务规则和规则集；模型文件只声明启用机场、优先顺序、敏感池目标及业务默认覆盖。模型按顶层字段覆盖共同源，不进行递归合并；`business-defaults` 单独按业务名覆盖默认项。

```sh
ruby scripts/build-config.rb
ruby scripts/build-config.rb --check
```

上述命令离线生成两份兼容版配置；`--check` 只检查这两份产物是否与维护源一致。新旧产物均无锚点、别名或 `<<` 合并，代理组的 `proxies`、`use` 使用行内列表并保留顺序。

填写当前模型启用机场的订阅、替换机场名称和调整监听地址、控制器密钥、DNS、TUN 后重新生成，再导入客户端。不要在生成产物中长期维护修改。源中的 `机场名称1`、`机场名称2`、`机场名称3`、`机场名称4` 是完整文本替换目标，不能先改成缩写；provider 键继续保留。首次订阅通过 DIRECT 获取。

## 新版试用：CF／TG

新版将配置维护分成三个入口，不需要修改生成器来调整业务默认、机场筛选或分流规则：

| 要修改的内容 | 维护位置 |
|---|---|
| 全局、DNS、TUN、嗅探、面板 | [settings.yaml](config-source/v2/settings.yaml)，使用原生 Mihomo 字段 |
| 机场订阅、地区顺序、准入、探针、业务菜单与默认出口 | [policy.yaml](config-source/v2/policy.yaml) |
| 有序业务规则及规则集 | [routing.yaml](config-source/v2/routing.yaml) |

```sh
ruby scripts/build-config-v2.rb
ruby scripts/build-config-v2.rb --check
```

生成器只读取这三个维护源，输出两份 v2 文件。`policy.yaml` 中，每个机场的订阅、地区顺序和筛选例外放在一起；业务 `default` 直接写最终出口，`four-default` 只覆盖四机场默认，`independent: true` 开放独立选点组，`extra` 追加既有特殊选项。三／四机场的启用机场和优先顺序集中在 `models`。填写订阅、替换完整的机场名称、调整设备参数后，重新生成再导入。

`settings.yaml` 用 `&direct_dns`／`&proxy_dns` 两个浅层锚点复用直连和代理 DNS 列表，修改定义处即可同步所有引用；导出文件仍完全展开。这沿用参考仓库的 [DNS 列表复用](https://github.com/HenryChiao/MIHOMO_YAMLS/wiki/%E7%AC%AC%E4%B8%89%E9%98%B6%E6%AE%B5%EF%BC%9A%E8%BF%9B%E9%98%B6%E7%AF%87#%E5%85%AD%E8%BF%9B%E9%98%B6-dns-%E5%AE%8C%E6%95%B4%E9%85%8D%E7%BD%AE) 思路。生成器先完成两模型的生成，再写文件；模型配置报错时不会只更新其中一份。

普通运行链路为“业务 select → 机场 fallback → 同区 url-test”：机场入口可见，按本机场地区顺序自动回退，不包含其他机场或机场4备用；仍支持手动固定候选。固定地区菜单直接引用名称指定的机场同地区 url-test，不增加 select 包装组；该机场同区不可用时不会跨机场或跨地区回退。机场4备用仅用于后台规则更新的回退链。业务也可选择独立组或辅助入口。普通测速使用 CF；Telegram 的机场入口使用 TG 地区组，固定地区仍复用普通 CF 政策。探针由菜单决定，不再按目标域名二次分类。

组展示依次为“顶层业务 → 下层可见组 → 隐藏组”。顶层按 `businesses` 的声明顺序，将默认代理、AI、CF、Telegram、Google、Github、下载、Speedtest 前置；下层按 `display-order` 将常用机场、专用及手选入口前置，启用隐藏家宽组时将其排在隐藏层首位，未列出的组保留原生成顺序。此顺序按使用与维护习惯安排，可在维护源调整；只改变组定义的排列，不改变组内候选、默认出口或分流规则。

每个组均配置图标。品牌业务保留可辨识的品牌图形；通用功能使用仓库内轻量 SVG，机场用固定配色和编号区分，TG 入口用纸飞机，地区组用对应旗帜。机场图标在各机场的 `icon`／`tg-icon` 中维护，地区、业务及辅助入口使用各自的 `icon`；规则更新使用 `rule-update-icon`。新增图标文件须与配置一起推送，远端图标 URL 才会生效；本地预览直接嵌入图标，仍不纳入 Git。

普通业务（包括 GLOBAL）不再展开订阅节点，单节点手选统一进入“全部节点”；选用这个入口的业务共享其中的节点选择。“全部节点”默认 REJECT，需主动选点。台湾限定、自建／家宽、低倍率等有筛选用途的直选组继续保留节点列表。

节点名称包含“住宅”时，默认不筛入普通组，包括低倍率、台湾直选及 CF 备用组；排除关键词集中在 `admission.default-exclude`。专用组、家宽组及全部节点允许筛入，仍遵守各自原有筛选条件。家宽入口同时识别“住宅”；订阅层保留这些节点，方便上述例外组使用。普通 TG 池同时将该排除条件并入 `filter`，使附加 TG 健康检查也跳过住宅节点；provider 的 CF 基准检查继续保留。v2／v3 均不再生成无引用的机场4 TG 备用组。

台湾限定站点使用 `region: 台湾` 和原生 `use` 声明，直接生成台湾节点的 select 菜单，按机场3 → 1 → 2（仅四机场）→ 4 排列，不自动跨机场换点。节点沿用手选准入，排除特殊标签及住宅节点；空菜单返回 REJECT。不再生成 `机场名称X-台湾` 测速组或 `台湾-机场名称X` 回退组。

| 使用场景 | 新版默认 |
|---|---|
| 普通业务、GLOBAL、规则更新 | CF：`https://cp.cloudflare.com/generate_204`，预期 204 |
| Telegram 机场入口下的地区组 | TG：`https://flora.web.telegram.org/apiw1`，预期 501 |
| Telegram代理 | 机场名称1-TG |
| 默认代理、Github、Google、FCM | 机场名称1 |
| CF | 机场名称1，使用普通机场／地区菜单，独立于 AI 选择 |
| Speedtest | 默认代理，随后列出机场及其他选项；跟随默认代理当前选择 |
| AI | 机场名称1日本独立 CF 选点组 |
| 金融、Talkatone | 三机场共用 AI 的独立组；四机场默认机场名称2香港独立 CF 组 |

其余普通业务（包括下载、Apple、哔哩哔哩及 GLOBAL）在三／四机场版均默认机场名称1；TikTok 默认 DIRECT。游戏平台、Speedtest、Kryptex，以及 Telegram、专用池、Emby、地区限定、隧道和隐私拦截保留各自默认设计。

原先所称的“敏感专用测速池”就是独立选点组：与对应普通组共用订阅和 CF 测速结果，独立保存选点、手动固定状态，不检测 IP 信誉。三机场一个专用入口、四机场两个，只向 AI、金融、Talkatone 开放。专用入口默认均为可见 `url-test`，直接在本机场指定地区的节点中选点，允许住宅节点。

日本家宽优先配置以 `# home-pool: 机场名称1-家宽` 保留在 `policy.yaml`，当前不生成该家宽组。需要时取消该行注释并重新生成：隐藏家宽组按日本地区与家宽关键词交集筛选，组内 `url-test`；外层专用入口自动改为 `fallback`，家宽优先、其他日本节点备用。已有手动固定状态需要在面板解除后才恢复自动。

新版将明确 CF 端点交给独立的 `CF` select，默认 `机场名称1`，不再跟随 AI，也不使用 AI 专用池。沿用 `cf_sensitive_domain` 的八项质询、管理 API／登录、Access 认证及探针端点；该规则先于国外 AI 集，避免重叠覆盖。其他 CF 托管站点及网站自身质询路径仍按原站点规则处理，不扩大覆盖；Cloudflare Tunnel 保持独立。兼容版仍沿用原有 AI 跟随行为。

Google／GitHub 探针及其自动组已移除；Google、下载等业务与现有 DNS 上游继续保留。节点筛选、域名覆盖、特殊节点隔离和统一延迟保持原有规则。GLOBAL 默认选择机场名称1。机场4备用和规则更新保留自动回退，规则更新最后以 DIRECT 兜底。CF 可达性不代表所有目标服务都可用。

主规则仅“进入有序业务子规则 → REJECT”。业务子规则先返回首个匹配出口；UDP 若不被该出口支持，就在外层拒绝，不继续匹配后续业务。无需 rematch 或逐条复制 UDP 护栏。[子规则实现](https://github.com/MetaCubeX/mihomo/blob/v1.19.30/rules/logic/logic.go#L167)、[UDP 检查](https://github.com/MetaCubeX/mihomo/blob/v1.19.30/tunnel/tunnel.go#L615)

新版组名去掉“优先”和 `-CF`，仅 TG 链保留 `-TG`，例如 `机场名称1`、`机场名称1-日本` 和 `机场名称1-TG`。多个业务选择同一个机场入口时，共用该入口的自动选点及手动固定状态；TG 入口独立保存状态。仍有效的业务手选保留，已删除或改名的选项回到新版默认；不清空缓存或创建旧名称别名。同一客户端切换新旧配置可能共享同名业务的选择状态，导入后检查实际选择。

此次吸收 [MIHOMO_YAMLS 的公共参数与菜单复用](https://github.com/HenryChiao/MIHOMO_YAMLS/wiki/YAML-%E9%94%9A%E7%82%B9%E7%BB%86%E8%B0%88%EF%BC%9A%E8%BF%9B%E9%98%B6%E9%85%8D%E7%BD%AE%E7%9A%84%E7%81%B5%E9%AD%82)、[分层过滤及显式节点来源](https://github.com/HenryChiao/MIHOMO_YAMLS/wiki/%E7%AC%AC%E4%BA%8C%E9%98%B6%E6%AE%B5%EF%BC%9A%E6%96%B0%E6%89%8B%E7%AF%87) 的做法：公共值只维护一次，provider 只排公告，自动池独立准入，`use` 明确限定机场，DNS 复用分流规则集。未引入 Smart、均衡策略或新的配置继承机制。

Github 组靠前展示，默认机场名称1；Copilot 功能先由 AI 规则接管，GitHub 网页、API 及普通资源再走 Github，`release-assets.githubusercontent.com`、`codeload.github.com`、LFS 存储端点 `github-cloud.githubusercontent.com`／`github-cloud.s3.amazonaws.com` 与容器、`pkg.github.com` 包仓库走下载；`download.proxmox.com` 全部路径走下载。域名规则不能区分同一 HTTPS 主机的上传、下载和元数据请求，GitHub 页面／API 的下载重定向由最终下载域名接管。包仓库补充在共享下载源中，兼容版也会生效。

Hugging Face 的 `router.huggingface.co`、`api-inference.huggingface.co`、`endpoints.huggingface.co` 和 `endpoints.huggingface.cloud` 后缀先走 AI，模型、数据集等其余下载保留下载分流。

游戏平台使用 PlayStation 与 Xbox 规则，不再将整个 Sony 集团纳入游戏；共用 Sony 认证、Microsoft 短链和 OneDrive 更新 CDN 继续由 CN 规则直连。TikTok 规则先于泛 CN，海外 CDN 跟随业务手选，默认仍为 DIRECT。金融集合先于电商父域；`aws.amazon.com` 及其子域走默认代理，不随 Amazon 零售分流。手工通用代理域名在全部明确业务域名之后、服务 IP 兜底之前匹配，避免共享 IP 归属覆盖域名政策；未知域名的国内 IP 直连兜底保留。

新版 CN 仍沿用 MetaCubeX 基准，由 Rules-Data 每日构建补回 ChinaMax 转换中丢失的精确主机名并删除异常的 `+.full`；保留上游排除项、原规则顺序及 DNS 引用，不扩大为父域直连。Steam 国内域名已包含在 `game_cn_domain`，新版不再重复加载独立 Steam 国内集。

新版移除 DNS代理组及 DoH 的 `#DNS代理` 强制出口，保留 `respect-rules: true`、节点域名独立解析、国内直连解析和 Fake-IP。DNS 上游连接恢复按路由规则选择出口；`strict-route` 是 TUN 路由限制，不保证 DNS 上游与目标网站使用同一节点。代理支持域名转发时，目标解析由对应出口完成。[Mihomo DNS 说明](https://wiki.metacubex.one/config/dns/)

国外 AI 集在 DNS 中也先于泛 CN，使用 Fake-IP 与代理解析；已核实 `kimi.ai`、`moonshot.ai`、`minimax.io`、`qoder.com` 为独立国际入口。国内 `kimi.com`、`moonshot.cn`、`minimaxi.com`／`minimax.cn`、`qoder.cn` 继续直连、real-ip。联网检测、时间及游戏等已有 Fake-IP 例外优先，重复的九项后缀统一由 `fakeip_filter_domain` 维护。

`z.ai` 国际平台在路由及 DNS 中显式优先于上游国内 AI 分类，使用 AI、Fake-IP 和代理解析；国内 `bigmodel.cn`、`chatglm.cn` 保持直连、real-ip。

百炼国际 API `coding-intl.dashscope.aliyuncs.com`、`dashscope-intl.aliyuncs.com`、`dashscope-us.aliyuncs.com`、`token-plan.ap-southeast-1.maas.aliyuncs.com` 及 QwenCloud 国际 API `maas.qwencloudapi.com` 精确匹配到 AI、Fake-IP 和代理解析，先于 CN 的共享云后缀。国内 `maas.qianwenaiapi.com` 精确匹配到直连、real-ip 和国内解析；其他云主机及 `qwen.ai` 保留原有分流。

## v3：Smart 内核与 OpenClash 自动切换

导入 [configfull_v3.yaml](configfull_v3.yaml)（三机场）或 [configfull_v3_4.yaml](configfull_v3_4.yaml)（四机场）。v3 保留原生 `url-test`，由 OpenClash 开启 Smart 内核及自动切换后转换；适配重点是让 Smart 正确识别学习目标。v2 和 `_new` 继续保留。机场、菜单、默认项、节点筛选、CF／TG 健康检查、DNS 和域名规则仍统一维护在 `config-source/v2/`，不新增一套 Smart 参数源。

```sh
ruby scripts/build-config-v2.rb --v3
ruby scripts/build-config-v2.rb --v3 --check
```

修改共同源后，分别运行不带 `--v3` 和带 `--v3` 的生成命令，更新两代产物。开启自动转换后的选点结构如下，三／四机场为 61／72 个组：

```text
业务 select（沿用现有默认与手选菜单）
├── 机场 fallback → 同机场按地区顺序回退 → 同机场同地区 Smart
├── 固定地区 → 同机场同地区 Smart
├── Telegram 机场 fallback → 同机场地区 Smart（TG 探针）
├── AI／金融／Talkatone → 独立 Smart（原机场、地区与住宅准入）
└── 全部节点／家宽／低倍率／台湾 → 原有 select
后台规则更新 → 原有 fallback 链 → DIRECT 兜底
```

导出文件中的组类型与 v2 完全相同。自动转换只将 `url-test` 叶子组改为 Smart，机场、规则更新及备用组继续 fallback。专用池也参与转换，但不与普通池合并；不增加跨机场或跨地区候选。可选的日本家宽优先仍由共同源的注释控制：启用后外层 fallback、家宽叶子 url-test，由 OpenClash 转换。Smart 在机场入口当前选中的地区内优化节点；机场地区顺序仍由 fallback 决定。

业务规则展平到顶层，让 Smart 取得实际命中的规则身份。Smart `77af4804` 的 SUB-RULE 只向外返回出口，SmartTarget 却取外层规则，导致同池的不同业务共用外层学习目标。v3 在每条策略组出口规则后自动补同条件的 REJECT 护栏，保留“不支持 UDP 时不穿透后续业务”的行为；DIRECT 等固定出口不用补。源规则仍只维护一次，产物的保护行是有意保留的，不能作为重复规则删除；未命中时会增加一次相同条件判断。

通用代理在共同源使用普通 RuleSet，无需 AND／NOT Google 包装或 v3 专项改写：Google 已先命中专属规则，v2 子规则与 v3 护栏均保留首命中语义；普通 RuleSet 身份能让 Smart 正确评估集合。七个上游分类列表（含成人内容）还原为 `category-*` 键名，自有通用代理与开发下载集合分别标为 `category-proxy`、`category-dev-download`，DNS 引用同步更新，URL、域名内容和 provider 数量不变。Smart 根据键名识别集合，不读取下载 URL；这避免把多个无关服务当成单一服务学习。OpenAI 补充集 `ai_extra_domain` 主要承载 ChatGPT／Codex／Sora 及认证、附件、语音依赖，与相邻的生产异步通道正则合为一条窄服务 OR，在 v3 中共用学习目标，避免过度拆散出口。v2 同步使用此合并规则，原先两项本就都走 AI，合并不扩大域名范围；v2 保留外层 SUB-RULE，Smart 学习适配仍应使用 v3。

Smart 开关和参数统一在 OpenClash 设置。建议开启 ASN 偏好：具体服务保留规则级学习，分类集合按目标网络学习，共享 CDN 或未知网络退回站点；关闭时仍按整个规则集学习。ASN 查询可能为尚未解析的域名先做 DNS 解析，增加解析依赖和等待，不能据此保证所有连接更快。未取得本地模型效果证据前，LightGBM、训练数据收集和自定义权重保持关闭／未配置。继承的 `tolerance: 50` 在 Smart 中是候选延迟排序容差，不是 url-test 的换点门槛，无需盲目调大。

配置健康检查仍只有 CF／TG；内核还会按条件探测目标 `/robots.txt`、目标 `/cdn-cgi/trace` 和节点出口（Cloudflare trace，失败后尝试 `api.ip.sb`、`ipwho.is`）。这些探测有缓存和限流，源码无总关闭开关，且直接通过待测节点发出，不受业务分流规则控制。

OpenClash 的设置必须与模板配合；原始 YAML 无法禁止客户端覆写：

| OpenClash 选项 | v3 使用方式 |
|---|---|
| `smart_enable`、`auto_smart_switch` | 均开启 |
| `enable_respect_rules` | 开启，否则会将模板中的 DNS 遵循规则改为 false |
| `custom_fakeip_filter` | 关闭，保留模板的有序 rule 模式过滤 |
| `urltest_address_mod`、`urltest_interval_mod` | 不覆写（0），保留 CF／TG 各自 URL、状态码及周期 |
| `smart_prefer_asn` | 建议开启，使集合规则按目标网络／站点区分学习 |
| 普通测速容差 `tolerance` | 不覆写（0），避免与自动转换的并发处理先后顺序影响结果 |
| `smart_tolerance` | 默认不覆写（0），继承 50；此处 0 不会把模板容差清零 |
| Smart 权重、LightGBM、训练数据收集 | 初始不配置／关闭，按真实使用数据决定是否启用 |

尤其不能统一覆写测速 URL：OpenClash 只替换地址，不同步替换 `expected-status`，会令 TG 的 501 与 CF 的 204 探针冲突。OpenClash 开启 TUN 时会重建该段，并关闭内核的 auto-route／auto-redirect／strict-route，由插件防火墙接管；不能把模板的 strict-route 当作设备实际状态，也不强行反覆写这些字段。现有手选缓存可能继续生效，导入后检查实际选择。

源码核对固定在 OpenClash `3b4ec32c` 与 Smart `77af4804`：[自动转换及探针覆写](https://github.com/vernesong/OpenClash/blob/3b4ec32c747c52aea1501e3b6d1b66c604715410/luci-app-openclash/root/usr/share/openclash/yml_rules_change.sh#L330)、[DNS／TUN 处理](https://github.com/vernesong/OpenClash/blob/3b4ec32c747c52aea1501e3b6d1b66c604715410/luci-app-openclash/root/usr/share/openclash/yml_change.sh#L567)、[SmartTarget 赋值](https://github.com/vernesong/mihomo/blob/77af4804d091d89b871c99b52d50915f4a600d81/tunnel/tunnel.go#L673)、[分类及学习粒度](https://github.com/vernesong/mihomo/blob/77af4804d091d89b871c99b52d50915f4a600d81/component/smart/target.go#L112)、[ASN 解析](https://github.com/vernesong/mihomo/blob/77af4804d091d89b871c99b52d50915f4a600d81/adapter/outboundgroup/smart.go#L1126)、[出口探针](https://github.com/vernesong/mihomo/blob/77af4804d091d89b871c99b52d50915f4a600d81/component/smart/exit.go#L48)。两份 v3 原文件通过普通内核检查；实际 OpenClash 转换代码处理后的文件通过同提交 Smart 内核检查；规则学习目标、筛选／显示属性、空池拒绝和 UDP 防穿透机制已有本地回环夹具验证。未在实际路由器部署验证。CI 只做生成一致性及已有普通内核的配置检查，不下载第二套内核或运行联网学习测试。

## 独立广告过滤

三代配置均不依赖 MosDNS 拦截。核心、PCDN、HTTPDNS 与 `ads-extended` 走「隐私拦截」，先于微信、阿里和通用国内直连；`ads-extended` 为地区及国际精选广告域名，容易影响推送等业务的 `ads-low` 保留在指定业务之后。独立使用 Fake-IP 时先满足本地和协议的真实地址要求，再为上述隐私规则保留 Fake-IP 映射，其中扩展集放在明确代理集合之后、首条宽泛业务 real-ip 之前，国内映射保持不变。Fake-IP 不等于拦截，最终动作由连接规则和「隐私拦截」选择决定。

`DIRECT` 是流量进入内核后的出口决定，不等于绕过内核。如果路由器防火墙已让连接绕开 Clash，或客户端使用外部解析且连接未携带可识别域名，连接层不能保证拦截；此时仍需 DNS 层过滤。

## 兼容版出口与手选

普通自动路径为：业务 select → 机场优先或固定地区 rematch → 共享目标分类 → 对应探针 fallback → 同机场同地区 url-test。同区池按延迟选点，跨地区链路先换同机场地区，再跨机场；固定地区始终留在选定地区。

| 默认政策 | 三机场 | 四机场 |
|---|---|---|
| AI | 机场名称1日本专用 Google 池 | 机场名称1日本专用 Google 池 |
| 金融、Talkatone | 与 AI 共用专用池 | 机场名称2香港专用 Google 池 |
| Netflix、Disney+、HBO、Prime Video、Spotify、Reddit | 机场名称1 → 3 → 4 | 机场名称2 → 1 → 3 → 4 |
| 机场名称1优先 | 机场名称1 → 3 → 4 | 机场名称1 → 2 → 3 → 4 |
| 成本优先 | 机场名称3 → 1 → 4 | 机场名称3 → 1 → 2 → 4 |

机场名称1按日本 → 香港 → 新加坡 → 美国；机场名称2按香港 → 日本 → 新加坡 → 美国；机场名称3按日本 → 新加坡 → 香港 → 美国。机场名称4按香港 → 日本 → 新加坡 → 美国 → 台湾 → 欧洲 → 其他排序兜底。

- 默认代理、Telegram代理、FCM、OneDrive、Google、下载、游戏平台、Kryptex、境外影音和 Speedtest 默认机场名称3优先。Microsoft站点、海外通讯、TikTok站点、海外社媒、海外电商、TVB站点也默认机场名称3优先。哔哩东南亚站点默认新加坡-机场名称3优先，台湾限定站点默认台湾-机场名称3优先；默认项不限制主动手选。
- `纯下载`、`开发下载` 合并为 `下载`，共用普通准入及地区顺序，不保留 `下载-…` 自动链路。AUR、codeload、Release 保留较早的下载业务优先级；PKGBUILD 中其他源文件按实际目标分流。下载组不出现在其他业务菜单里。
- 普通业务可选各机场优先、五地区的各机场优先、自建家宽、全部节点、DIRECT，以及符合普通准入的原始订阅节点。隐私拦截另有 REJECT、REJECT-DROP；仅 Emby 可选 `低倍率/MITM节点`。
- 明确 CF 质询、管理 API、Access 等分流合入 AI，共用 AI 业务选择；不再单设 CF 业务组。CF 探针、普通 CF 物理组、DNS代理和 Cloudflare Tunnel 继续保留。
- 只有 AI、金融、Talkatone 可选专用池，业务入口保持 select。机场名称1日本 Google／CF 两个池恢复为 url-test，按延迟选点，三机场的金融、Talkatone 共用这两个池；日本地区识别包含“东京”。四机场另有机场名称2香港 Google／CF 两个 url-test 池，金融、Talkatone 默认使用香港 Google；三项敏感业务均可手选四个池。专用 url-test 组均设为 `hidden: false`，可在面板查看。默认 Google，CF 相邻备选；同一专用池的选点状态由选用它的业务共用，并与普通池分开。已有手动固定选点在重载、重启后保留，解除固定后恢复自动选点。默认不自动跨探针、地区、机场或直连；仍可主动改选普通政策、其他地区或实际节点。
- `自建/家宽节点` 是共享手选入口，换点影响所有选用它的业务。识别明确自建、家宽或独立英文标签，不以运营商名称判断。机场名称2订阅统一追加 ` [家宽]`，请确认订阅性质，替换机场名称时保留此后缀。
- 大小写不敏感的 `MITM|pornhub` 从所有自动池、普通业务及 GLOBAL 的原始节点列表、自建家宽入口排除。它们仅能从 `全部节点`、`低倍率/MITM节点` 显式手选；这两个入口首项及空池均为 REJECT。低倍率入口限制港日新及既有倍率／标签，其他地区特殊节点可在全部节点中选择。
- GLOBAL 使用 Google 物理回退组和手选入口，其引用链不含 rematch、业务组、专用池或低倍率/MITM 入口；可通过全部节点手选特殊节点。

普通池继续保留倍率、机场名称1香港质量限制、机场名称3日新独立 CTCU 排除（保留 CTCUCM）及美国低倍率例外。自动候选之外的普通节点仍可手选；特殊节点按上述入口选择。成本取舍通过业务默认与机场、地区顺序表达，不承诺实际节省比例或动态评估 IP 信誉。

上述八个业务的默认出口调整不改变 AI、金融、Talkatone 专用池及其他媒体业务默认项；新加坡、台湾业务保留同地区跨机场回退顺序。

各业务 select 保存独立选择；直接手选实际节点互不影响，选择共享辅助组则共用它的内部选择。独立自动池不代表独占节点、出口 IP、带宽或健康记录。同机场同地区仍可能换 IP，固定出口需求应手选实际节点。

## 兼容版探针与分流边界

| 探针 | URL | 预期状态 | 用途 |
|---|---|---|---|
| Google | `https://www.gstatic.com/generate_204` | 204 | 其余自动目标的通用基准 |
| CF | `https://cp.cloudflare.com/generate_204` | 204 | 明确质询/API/探针及指定站点 |
| GitHub | `https://github.com/robots.txt` | 200 | GitHub 相关目标与规则更新 |
| TG | `https://flora.web.telegram.org/apiw1` | 501 | 顶层机场优先链路中的 Telegram 域名/IP |

分类顺序：作用域内的 Telegram → GitHub 主站/API/Raw/codeload/Release 明确域名 → CF 明确端点 → 其余 GitHub → Google。GitBook 保留下载业务，但不强行归类 GitHub。业务规则和探针分类均不再按 CF 官方 IP 段或 Pages/Workers/R2 等共享托管后缀接管未知站点；不再下载宽泛 CF 域名及 IP 规则。配置的 IPv6 默认关闭。

`cf_sensitive_domain` 共维护八项：独立质询 `challenges.cloudflare.com`；管理 API `api.cloudflare.com`／`api.fed.cloudflare.com`；管理登录后缀 `dash.cloudflare.com`／`dash.fed.cloudflare.com`（包含 `one.dash.cloudflare.com`）；旧 Zero Trust 入口 `dash.teams.cloudflare.com`；Access 认证后缀 `cloudflareaccess.com`；探针 `cp.cloudflare.com`。精确端点与受限后缀分别覆盖质询、控制面和认证，不扩大到普通托管站。管理/API 入口的存在不等于它们均强制要求高信誉 IP；本配置将其与质询入口统一选路。[CF 控制面与认证域名](https://developers.cloudflare.com/cloudflare-one/traffic-policies/global-policies/)、[Access 认证接口](https://developers.cloudflare.com/cloudflare-one/access-controls/authenticate-agents/)。

业务分流和探针分类复用同一名单：业务指向 AI，探针分类仍使用 CF。其他 CF 主页、CDN 及托管站点按已有业务或普通规则处理。`linux.do` 的 CF 特例已移除。AI、下载、通信、Tunnel、DNS、隐私拦截和明确直连仍保留各自用途，Docker 等既定 R2 下载端点继续走下载。

去除特例后，使用 Google/Cloudflare 公开 DNS 的 IPv4 地址和实际规则快照核对，两模型中的 `linux.do`、`connect.linux.do`、PackyAPI 的 `.com`／`.ai` 主站及已解析的文档/API 子域、当前端点 `cf.api.fan` 均命中 `MATCH,默认代理`，无需另加域名规则。该核对不固化为逐站点回归；公开 DNS 地址及上游规则变化可能改变未来结果。[PackyAPI 当前入口与 API 端点](https://docs.packyapi.com/docs/register/)。

`challenges.cloudflare.com` 的 Turnstile 脚本随 AI 选择；默认专用池路径下，ChatGPT 与该质询入口共用池内选点。网站自身 `/cdn-cgi/challenge-platform/…` 的 JS 质询仍随网站域名分流。域名规则不能识别 HTTPS 路径，不增加 MITM。CF 探针 204 不代表质询成功；AI 手选普通政策时仍按目标分类使用 Google／CF 物理组，不保证最终节点相同。AI 改选出口或专用池故障回退仍可能更换 IP，其他业务的网站与质询入口也未必使用同一出口。[Turnstile 脚本](https://developers.cloudflare.com/turnstile/get-started/client-side-rendering/)、[JS 检测路径](https://developers.cloudflare.com/cloudflare-challenges/challenge-types/javascript-detections/)、[质询出口限制](https://developers.cloudflare.com/cloudflare-challenges/concepts/how-challenges-work/)。

AI 补充由 Rules-Data 的 `ai-extra` 规则集经 `ai_extra_domain` 接入配置，数据维护见 Rules-Data 仓库。它与国外 AI 集位于宽泛国内域名、通用代理和 CF 明确端点之前，国内 AI、明确下载及现有隐私规则保持优先。第一方后缀覆盖认证、API、ChatGPT/Codex 控制通道、桌面资源及附件；专属 Azure/CDN 主机使用精确匹配，LiveKit 仅限定既有专属子域，不扩大到整个共享云平台。桌面更新补入 `oaisidekickupdates.blob.core.windows.net`；既有 Statsig 遥测拦截不因 AI 补充而放行。[官方桌面端点](https://learn.chatgpt.com/docs/enterprise/govcloud-configuration)、[上游 OpenAI 集](https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geosite/openai.list)。

社区补充覆盖附件存储 `fileserviceuploadsperm.blob.core.windows.net`、功能配置 `featuregates.org`／`featureassets.org`／`prodregistryv2.org`、登录 CDN 和历史 Arkose 验证码主机。共享平台只列具体主机，不整体接管 Azure、Auth0 或 Arkose。异步回复通道使用锚定的 `DOMAIN-REGEX` 覆盖 `chatgpt-async-webps-prod-区域-编号.webpubsub.azure.com`，并保留历史生产主机 `fp-async-webps-prod.webpubsub.azure.com`；不覆盖 staging 或任意 Web PubSub 服务。旧客户端记录用于兼容，不能证明最新客户端仍调用所有主机。[附件下载记录](https://github.com/lencx/ChatGPT/issues/1033)、[功能配置记录](https://github.com/terminalcommandnewsletter/everything-chatgpt#statsig-feature-gates)、[社区规则](https://github.com/imetn/SurgeToolkit/blob/main/Rules/ai.list)、[异步通道故障记录](https://github.com/EFForg/privacybadger/issues/2949)。

官方 Remote Control 的配对、主机发现和中继属于此次 AI 域名核对范围。社区日志确认 `wss://chatgpt.com/backend-api/wham/remote/control/server` 和桌面云端通道 `wss://codex-cloud-backend.chatgpt.com/`；它们与 `codex-cloud-environments.chatgpt.com` 均被现有 `chatgpt.com` 后缀覆盖，不重复添加子域名规则。回归验证这些域名的 AI 分流和选择隔离，不代表真实配对、长连接或重连已验证；绕过系统代理的连接仍需实际进入代理/TUN 才能应用规则。自定义 SSH 主机不按端口泛归 AI。[Remote Control 日志](https://github.com/openai/codex/issues/39856)、[桌面云端 WebSocket 排查](https://github.com/openai/codex/issues/49829)。

已有第一方后缀作为本地覆盖保障保留，不照抄外部 AI 集的所有条目；专属 CDN 和动态 Azure 通道只补缺口。`api.statsig.com` 的既有隐私拦截保持优先，即使部分客户端使用它初始化配置，也不在本次补齐中自动放行。

TG 只覆盖三机场的两种、四机场的三种顶层机场优先。两模型分别有 11、16 个 TG 隐藏组，测速叶子与上层回退均使用同一 URL、预期 501。固定地区选项继续使用 Google／CF／GitHub 分类；GLOBAL 及敏感专用池保持原探针。TG 作用域从模型的 `priority-order` 自动推导，不另维护一份策略名单。

501 是 DC5 HTTPS 端点对 HEAD 的实测响应，不是官方健康 API 的长期状态码承诺。它近似反映该端点响应，不能证明其他 DC、实际 TCP 目标、MTProto 业务或媒体访问正常。非 501、超时和 TLS 失败均不符合预期，不自动换成 Google／CF。Google、CF、GitHub 同样只验证单个 URL，不代表敏感业务登录、风控、整页资源、解锁或带宽。

探测调度按 Mihomo v1.19.30／v1.19.31 的实际实现分层理解：

| 层级 | 实际周期与按需行为 | 取舍 |
|---|---|---|
| 机场 provider 基准探针及附加 URL | 75 秒，`lazy: false`；启动也会检查 | 从 60 秒略调至 75 秒，保留备用节点和手选节点的持续健康记录 |
| 普通及敏感专用 url-test 叶子池（仅 `use`） | 复用 provider 的 75 秒周期，无独立计时器 | 不另设重复周期；各目标仍有独立健康记录 |
| 备用机场 fallback（仅 `use`） | 声明 30 秒、`lazy: true`，但已有 provider 的 75 秒周期优先 | 保留统一 fallback 参数；这里的 30 秒不会加速物理节点探测 |
| 顶层机场优先、规则更新 fallback（仅 `proxies`） | 独立 30 秒，`lazy: true` | 活跃时及时复核子组出口；子组选点变化不会自动更新父组健康记录 |
| 固定地区 fallback（`proxies` + `use`） | 子组入口独立 30 秒、按需；备用机场物理节点复用 75 秒 | 两层分别验证入口和物理节点，不将全部节点改为 30 秒 |
| 业务及手选 select | 无周期探测计时器 | 选择或使用下层入口可使其活跃；面板手动测速另计 |
| 订阅与规则资源刷新 | 86400 秒 | 属于资源更新，不是连通性检查，保持每日刷新 |

provider 正常定时轮次由每小时 60 次降至 48 次，减少 20%；这不是总探测请求或流量下降 20% 的承诺，启动、手动测速、故障复测及父组探测仍存在。`lazy: true` 的计时器仅在近期被使用时执行，但启动检查仍会执行，父组探测也可能使下层活跃。保留 provider 持续检查，避免把此次小幅调整变成冷备用策略。

每次探测超时保持 5000ms，给移动网络建连、TLS／QUIC 留出余量；缩短容易误判，延长则增加失败等待。嵌套子组沿用请求上下文，不按层数叠加 5 秒。provider 一轮共享最多 10 个并发任务，每个任务开始后独立计时；大量失败节点会产生排队，一轮可能超过周期，此次调整不降低单轮并发峰值。已开启 `unified-delay: true`，成功探测追加第二次 HEAD，以减少握手耗时对延迟测量的影响。

url-test 的 `tolerance: 50` 是 50ms 延迟差：当前节点健康时，候选须快过此差值才切换，避免移动网络抖动导致频繁换点；当前节点失效或消失时不受该差值限制。它不是等待时间或失败防抖。选点有 10 秒缓存，订阅变化、失效和恢复也可能受缓存影响。`max-failed-times: 3` 保持不变：约 5 秒窗口内累计 3 次符合条件的拨号失败会触发复测，连接拒绝可立即触发；并非连续三轮探测失败，慢速失败或 UDP 丢包也不保证触发。75 秒／30 秒均不是恢复时限，实际还受缓存、任务排队和父组健康记录影响。

相同 provider、URL 的额外候选取并集并去重，状态码须一致；组数不等于探测请求数，也不意味着跨 provider 或父子层全局去重。自动池使用完整正向 `filter`，保证额外探针遵守准入。低倍率入口的 `filter-regions` 复用地区识别，`filter-tags` 保留倍率和标签；这些维护字段不写入内核配置。

内核使用 HEAD 并校验状态码，不检查正文、不跟随重定向。测速 API 在状态码不符时仍可能返回延迟，选路依据对应 URL 的 `extra[url].alive`。空池使用 REJECT；有候选但全部探测失败时内核仍可能尝试首节点，不等同于空池拒绝。

TCP、UDP 共用业务规则。UDP 命中首个业务后，所选出口不支持 UDP 就拒绝，不继续匹配其他业务，也不会按 UDP 能力另选节点；需保留订阅能力声明并手选支持 UDP 的节点。FCM 先匹配既有域名集，缺失时仅用 TCP 5228–5230 与 Google IP／AS24424 的交集补足；Google 443、UDP、非 Google 地址不会只因端口进入 FCM。

OneDrive、Telegram代理保留独立业务选择；Pixiv 归入海外社媒。国内明确直连规则优先，业务手选不覆盖更早的固定直连规则。Apple、哔哩哔哩、Cloudflare Tunnel 默认直连并保留手选；Tunnel 专用规则限制既定端点及 TCP/UDP 7844，保留真实 IP 解析。

## 兼容版迁移与设备使用

旧版本从 Git 历史获取；现有文件继续作为正式导入入口。旧 `纯下载`／`开发下载` 选择不会自动迁移到 `下载`，旧普通日本池名称也已从敏感业务菜单移除。失效选择回到业务首项；仍有效的普通节点选择继续保留，新默认不覆盖有效缓存选择。迁移后核对自己的业务选择；Emby 和全部节点首次需要主动手选。

本次将 `通用代理` → `默认代理`、`DNS出口` → `DNS代理`、`Telegram` → `Telegram代理`、`Google FCM` → `FCM`。四个新组名隔离旧名称的选择缓存，首次加载新组使用新的三优先默认项；不保留旧名称别名。`store-selected: true` 继续保存新组及其他业务的选择，不清空全局缓存。

进一步更名：`Microsoft` → `Microsoft站点`、`境外通信` → `海外通讯`、`TikTok` → `TikTok站点`、`境外社媒` → `海外社媒`、`境外电商` → `海外电商`、`TVB` → `TVB站点`、`哔哩东南亚` → `哔哩东南亚站点`、`台湾限定` → `台湾限定站点`。这八组也隔离旧选择，首次使用三优先默认项，并保留新加坡、台湾地区偏好。

名称不变的 `规则更新` 若固定过已移除的子组，应在面板解除固定选择，或使用控制器 `DELETE /proxies/{URL编码组名}` 恢复自动。订阅移除节点也不是即时撤销：v1.19.30 的 url-test 有 10 秒选点缓存，空池可能短暂保留旧节点，再收敛到 REJECT。上层 fallback 根据子组对应 URL 的健康记录切换；订阅更新和子组 `now` 的变化不会直接清除该记录，还需复测确认。

切换出口通常只影响新连接。临时统一业务出口可切换全局模式并在 GLOBAL 手选，结束后切回规则模式；境外 DoH 仍使用独立的 DNS代理。面板直接测 rematch 延迟可能失败，应通过实际代理入口访问目标，并结合连接日志确认出口。

OpenClash 使用原始模板并关闭 Smart 自动转换，设置 `auto_smart_switch=0`；保持 url-test／fallback 类型和规则模式。仅关闭 ASN、LightGBM 不能替代关闭 Smart，已经转换的运行配置应从原始模板重新加载。

两配置均显式使用 `tun.device: tun0` 支持裸核启动；安卓和路由客户端可自行覆写设备名，macOS 裸核使用 `utun` 开头名称。保留 system 栈、MTU 9000；客户端可能覆写 TUN、DNS 端口和路由，应核对实际运行配置。手机独立加载需支持这些 Mihomo 字段；仅设置 Wi-Fi HTTP 代理不能承载 Android FCM 推送，独立代理应使用 VPN/TUN 接管。iOS APNs 不归入 FCM。

境外默认解析及对应 `nameserver-policy` 中的 Cloudflare／Google DoH 均通过 `#DNS代理` 显式选路，继续并发查询。`DNS代理` 默认使用 `机场名称3优先-CF`，复用普通机场／地区 CF 实体组、家宽入口和普通节点手选；不经过 rematch，不引用敏感专用池、下载或 MITM 组，也不提供 DIRECT。国内、节点域名、引导解析及 Fake-IP 策略保持不变；`respect-rules: true` 保留，显式出口优先生效。DNS 自动菜单统一使用 CF 物理组；GLOBAL 继续使用 Google 物理组，不新增自动池或探针。CF 健康记录建立后，Google 探针故障不会决定 DNS 自动出口；Cloudflare／Google DoH 仍保留双上游冗余。

修改 Google、默认代理或 GLOBAL 选择不会改变上述 DNS 出口。DNS 手选只保证新建连接采用所选策略，已有 DoH 长连接和解析缓存可能继续使用；排障时重启内核可排除旧状态，不额外运行监听或清缓存脚本。统一 DNS 出口不保证跟随每项业务的实际节点，也不能控制机场服务器的远端解析；BrowserLeaks 的国家数量不作为正确性标准。

## 构建与验证

配置生成依赖 Ruby；配置测试另需 Python 3 与 GNU `timeout`；规则集校验与配置回归使用本地 Mihomo v1.19.30 与 Rules-Data 克隆。Python、Ruby 仅使用标准库。规则数据不在本仓库构建，其来源、构建、校验与发布见 [Rules-Data](https://github.com/7ac9d42/Rules-Data)。

规则集校验与配置回归从 `RULES_DATA_DIR` 指定的 Rules-Data 克隆读取 `mihomo/` 与 `metadata/manifest.json`，未设置时默认读取 `.data`。本地先浅克隆 Rules-Data，再执行：

```sh
git clone --depth 1 --branch main https://github.com/7ac9d42/Rules-Data.git /path/to/Rules-Data
RULES_DATA_DIR=/path/to/Rules-Data ruby scripts/validate-rules.rb
```

不带参数时校验全部 `configfull*.yaml`；校验会确认配置中所有规则 provider 指向 Rules-Data `main` 的对应产物，并按 `metadata/manifest.json` 核对每个文件的 path、behavior、format 与 sha256。只校验指定配置时重复传入 `--config`：

```sh
RULES_DATA_DIR=/path/to/Rules-Data ruby scripts/validate-rules.rb --config configfull_new.yaml --config configfull_new_4.yaml
```

配置检查使用独立只读 CI，在配置、维护源、回归脚本或相关校验／工作流变化时触发，也可手动运行；Rules-Data 更新不触发。CI 只浅克隆一次 Rules-Data `main` 到 `.data`，使用 runner 预装 Ruby/Python、缓存固定 v1.19.30 内核，以矩阵并行执行 v1、v2／v3 的生成一致性、`static` 检查与规则集校验，不下载外部规则快照、不等待故障切换、不重复运行第二内核。

新版检查默认 `static`；运行机制变更时按需使用 `smoke`，复用本地代理／DNS 夹具验证 CF／TG 菜单、Speedtest 跟随、UDP 首命中、DNS/GLOBAL、地区手选及独立选点，不下载外部规则快照、不复制旧版完整测试。模拟流量不代表公网业务可用。

检查中的探针参数和业务默认读取 `policy.yaml`，调整这些值无需另改测试；CF／TG 分工、有效引用和独立组隔离仍受检查。动态用例显式设置自己的手选场景，不依赖当前业务默认。

```sh
RULES_DATA_DIR=/path/to/Rules-Data python3 scripts/test-config-v2.py --mihomo /path/to/mihomo-v1.19.30
RULES_DATA_DIR=/path/to/Rules-Data python3 scripts/test-config-v2.py --suite smoke --mihomo /path/to/mihomo-v1.19.30
```

以下分级仅用于兼容版回归：

| 回归级别 | 覆盖范围 |
|---|---|
| `static` | 两产物生成一致性、两份配置基础加载及引用／循环／菜单／专用池隔离；不下载外部规则 |
| `smoke` | 两模型关键业务及默认出口、业务更名后的选择迁移、日本专用池按延迟选点与故障切换、手选在池类型变更及重载／重启后保留和解除固定、四类探针分类及 TG 作用域、UDP、Fake-IP、GLOBAL |
| `full`（默认） | 再验证节点准入、探测范围／去重、故障隔离／恢复、同区测速、DNS 策略及实际出口／上游冗余／CF 与 Google 探针隔离、手选重载／重启、订阅移除及空池 |

```sh
RULES_DATA_DIR=/path/to/Rules-Data python3 scripts/test-config.py --suite static
RULES_DATA_DIR=/path/to/Rules-Data python3 scripts/test-config.py --suite full --mihomo /path/to/mihomo-v1.19.30
RULES_DATA_DIR=/path/to/Rules-Data python3 scripts/test-config.py --suite smoke --mihomo /path/to/mihomo-v1.19.31
```

`--mihomo` 默认为 `MIHOMO_BIN` 或 PATH 中的 mihomo；`RULES_DATA_DIR` 未设置时默认读取 `.data`。测试从本地 Rules-Data 克隆加载规则集并核对 manifest，不访问公网规则 URL；规则缺失或校验失败时不退化为模拟规则。

运行回归需允许回环监听。测试使用公开规则与本地模拟代理，不使用真实机场订阅，不验证公网端点、设备 TUN、吞吐、长期推送或媒体解锁；生成和测试不部署到设备。

域名回归保留认证、远程通道、CDN 重叠及动态主机的代表见证，不逐条重测同类域名；规则产物的完整一致性由 Rules-Data 构建负责。AI 选择切换只验证规则集与动态规则两类入口，组名缓存迁移只运行一模型；两模型业务默认出口和机场差异仍分别验证。

## 项目文件与实现依据

```text
configfull_*.yaml                           可导入的正式配置
config-source/common.yaml                   共同维护源
config-source/three-airports.yaml / four-airports.yaml  模型差异
scripts/build-config.rb                     兼容版两模型离线生成及一致性检查
config-source/v2/                           新版设备设置、出口政策、有序规则
scripts/build-config-v2.rb                  新版／v3 两模型离线生成及一致性检查
scripts/test-config-v2.py                   新版精简 static / 按需 smoke
scripts/test-config.py / mihomo_fixture.py   共用配置回归、回环夹具与规则集加载
scripts/validate-rules.rb                   配置校验及 Rules-Data manifest 核对
icon/                                       组图标
.github/workflows/config-check.yml          配置变更及手动检查
```

规则集产物与来源在 [Rules-Data](https://github.com/7ac9d42/Rules-Data) 维护。

历史配置从 Git 查阅，临时诊断脚本与研究笔记不作为项目文件维护。实现语义以官方文档及固定版本源码为准：

- 健康检查、HEAD 与状态码：[adapter.go](https://github.com/MetaCubeX/mihomo/blob/v1.19.30/adapter/adapter.go)、[健康检查配置](https://wiki.metacubex.one/config/proxy-groups/)、[parser.go](https://github.com/MetaCubeX/mihomo/blob/v1.19.30/adapter/outboundgroup/parser.go)、[healthcheck.go](https://github.com/MetaCubeX/mihomo/blob/v1.19.30/adapter/provider/healthcheck.go)。
- 候选、选点与手选缓存：[groupbase.go](https://github.com/MetaCubeX/mihomo/blob/v1.19.30/adapter/outboundgroup/groupbase.go)、[urltest.go](https://github.com/MetaCubeX/mihomo/blob/v1.19.30/adapter/outboundgroup/urltest.go)、[fallback.go](https://github.com/MetaCubeX/mihomo/blob/v1.19.30/adapter/outboundgroup/fallback.go)、[selector.go](https://github.com/MetaCubeX/mihomo/blob/v1.19.30/adapter/outboundgroup/selector.go)、[proxies.go](https://github.com/MetaCubeX/mihomo/blob/v1.19.30/hub/route/proxies.go)；组包装器见 [config.go](https://github.com/MetaCubeX/mihomo/blob/v1.19.30/config/config.go#L895)。
- 重匹配与 UDP：[rematch.go](https://github.com/MetaCubeX/mihomo/blob/v1.19.30/adapter/outbound/rematch.go)、[tunnel.go](https://github.com/MetaCubeX/mihomo/blob/v1.19.30/tunnel/tunnel.go)；设备设置见 [DNS](https://wiki.metacubex.one/config/dns/)、[TUN](https://wiki.metacubex.one/config/inbound/tun/)。
- TG 端点：[Telegram DC 域名与传输](https://core.telegram.org/mtproto/transports#uri-format)、[Web K 的 apiw1 配置](https://github.com/morethanwords/tweb/blob/master/src/lib/mtproto/dcConfigurator.ts)；CF 分类仅引用维护源中的明确端点名单。
- 推送接管范围：[Google FCM 网络要求](https://firebase.google.com/docs/cloud-messaging/network-configuration)、[Apple APNs 网络要求](https://support.apple.com/en-ca/102266)。

## 使用声明与致谢

沿用上游要求：禁止转载或发布至中国大陆平台；使用者应遵守所在地法律法规。本项目仅用于学习研究，不保证规则完整性、准确性或适用性，请勿用于商业或非法用途，使用风险由使用者承担。

感谢上游项目及 [Mihomo](https://github.com/MetaCubeX/mihomo)、[OpenClash](https://github.com/vernesong/OpenClash)、[ACL4SSR](https://github.com/ACL4SSR/ACL4SSR)、[Custom_OpenClash_Rules](https://github.com/Aethersailor/Custom_OpenClash_Rules)、[blackmatrix7](https://github.com/blackmatrix7/ios_rule_script)、[meta-rules-dat](https://github.com/MetaCubeX/meta-rules-dat)、[SSTap-Rule](https://github.com/FQrabbit/SSTap-Rule) 等配置、规则和工具来源。各资源许可与署名要求以上游为准。
