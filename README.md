# aiclu

Xiangyu 的个人 Scoop bucket。

## RemoteX

Windows x64 只需一个安装命令。首次使用本仓库时，先添加 `aiclu`。安装后从开始菜单或终端 `remotex` 启动。

```powershell
scoop bucket add aiclu https://github.com/aiclu/scoop-bucket.git
scoop install aiclu/remotex
```

### 自动选择安装包

首次安装、升级到新版本或强制重装时，清单会检查本机的 .NET 10 Desktop Runtime（x64），只下载或复用一个程序包。

| 检测结果 | 选择的包 | 2.0.17 下载大小 |
| --- | --- | --- |
| 找到可用的 x64 桌面运行时和匹配的核心运行时 | 框架依赖版 | 约 21.5 MB |
| 没有安装、仅有其他主版本、只有基础运行时或检测失败 | 自包含版 | 约 89.6 MB |

两种包共用同一个 `persist` 数据目录。安装脚本不会安装或卸载系统运行时。若是多人共用的全局安装，检测依据是执行安装的用户环境。

同版本普通更新不会重新检测。如果安装或卸载了 .NET 10 桌面运行时，或要让旧清单安装的同版本立即切换，请先从托盘退出 RemoteX，运行 `scoop update` 同步仓库，再运行 `scoop update remotex -f`。

### 更新与卸载

更新前从托盘退出 RemoteX，再运行 `scoop update` 和 `scoop update remotex`。卸载用 `scoop uninstall remotex`，普通卸载保留持久化目录。**`scoop uninstall -p remotex` 会删除持久化数据和其中的备份。**

### 数据与旧版升级

- 个人安装使用 Scoop 原生 `persist`。安装目录的 `data` 指向 `<Scoop 根目录>\persist\remotex\data`，包含配置、默认 SQLite 数据库、附加数据源定义、Protocols、.icons、.locality 和默认日志。与普通版的 AppData 隔离。全局安装的持久化目录由该机器上的用户共享，个人凭据建议使用个人安装。
- 从旧便携版升级前请先备份并退出托盘。首次个人安装若尚无持久化目录，会从上一个便携版本复制上述默认文件和 SQLite 伴随文件，保留原件。已有 `data` 时优先复用。全局安装不自动迁移。自定义数据库、脚本和外部路径请单独备份并检查，确认连接正常后再清理旧版。
- 旧版若使用 AppData，程序不会自动读取或合并它。如需迁移，退出程序后先备份两边数据，再把 `%APPDATA%\RemoteX` 的配置、默认数据库和 Protocols 以及 `%LOCALAPPDATA%\RemoteX` 的 .icons 和 .locality 复制到空的持久化目录。检查 RemoteX.json 的 `SqliteDatabasePath`，要使用已复制的默认库请设为 `./RemoteX.db`。显式绝对路径仍指向原库。
- 已发布的 2.0.15 不识别 `SCOOP_MANAGED`，仍从程序目录读写。使用本清单安装该版本时，安装后从持久化目录复制，Scoop 升级或普通卸载前再保存快照，原目录保留为 `before-snapshot-*`。此版本运行时请备份程序目录，勿用内置更新。旧清单同版本不会自动重装。
- 支持 `SCOOP_MANAGED` 的新版本直接读写持久化目录，“关于”页可复制更新命令。此前的桌面快捷方式和开机启动项需重新创建以使用 `current`。

### 清单维护

GitHub Actions 每 6 小时检查一次，也可在 Actions 中手动运行 Sync RemoteX。只跟踪正式版，核对对应标签的 LICENSE、两种 x64 ZIP 的 GitHub SHA256 摘要和包内的 `RemoteX.exe`、`updater.exe`，全部通过才更新 main 分支的清单。需要仓库允许 Actions 写入 main。包名或 .NET 主版本改变时同步修改脚本与清单。

Scoop 先取经过固定哈希校验的 LICENSE（约 34 KiB），再由安装脚本通过 Scoop 下载器获取选中的 ZIP，使用独立缓存和 SHA256 校验。请使用近期版本的 Scoop。单独执行 `scoop download remotex` 只会缓存 LICENSE。

如果升级时 ZIP 下载或校验失败，Scoop 可能已解除旧版的 `current` 链接。先保留旧版本和持久化数据，不要执行 `scoop cleanup` 或带 `-p` 的卸载。旧版本仍在时，可用 `scoop reset remotex@2.0.16` 恢复入口（将示例版本换成实际旧版本），排除故障后再运行 `scoop update remotex`。

本地用 PowerShell 7 运行 `./scripts/test-remotex.ps1` 离线检查选包逻辑。运行 `./scripts/update-remotex.ps1 -Verify` 可下载并验证当前清单与最新正式包，不改写清单。

## Argus

Windows 任务管理器，支持 x64 和 ARM64。仅支持当前用户安装。安装和卸载前请退出 Argus，包括托盘进程。

```powershell
scoop install aiclu/argus
argus-update
scoop uninstall argus
```

更新全部 Scoop 应用可运行 `argus-update -All`。这两个更新命令都会先尝试正常关闭 Argus，更新结束后仅恢复原先运行的实例。若 Argus 仍驻留托盘，请在 25 秒内手动退出，超时会取消更新。直接运行 `scoop update *` 时，Scoop 默认跳过正在运行的应用。

首次安装会将 `%APPDATA%\dev.argus.taskmanager` 和 `%LOCALAPPDATA%\dev.argus.taskmanager` 中的文件分别迁移到 `persist\argus\roaming` 和 `persist\argus\local`，校验 SHA256 后在原路径建立目录联接。若同一份配置两边都存在，先备份并手动解决冲突。不要同时使用独立安装版或在应用内升级。

普通卸载移除本清单对应的两个联接，保留数据供重装使用。**`scoop uninstall -p argus` 会同时删除持久化目录，包括从 AppData 迁入的配置和历史记录。**

清单包含 `checkver` 和 `autoupdate` 规则，使用上游发布页的 `SHA256SUMS.txt`。现有 RemoteX 定时任务不更新 Argus。

### Argus 管理员运行

运行 `argus-update -CheckAdmin` 只检查当前账户，不启动或退出 Argus。已安装旧版清单但程序版本相同时，先从托盘退出 Argus，再用 `scoop update argus -f` 重新应用清单。

| 检查结果 | 含义与处理 |
|---|---|
| `Absent` | 未发现当前账户的管理员任务和受保护副本。 |
| `Synced` | 计划任务指向预期的受保护副本，授权来源匹配当前安装，副本与主程序的 SHA256 一致。 |
| `Stale`、`SourceMismatch` | 副本内容或授权来源已变化。关闭管理员运行，从 Scoop 当前版本启动 Argus，按需重新开启并复查。 |
| `Incomplete`、`TaskMismatch`、`Leftovers` | 任务、授权文件或副本不完整、不匹配，或关闭管理员运行后仍有文件残留。请在 Argus 中检查系统组件。 |
| `Unknown` | 无法核实状态，请检查任务计划程序和当前账户的读取权限后重试。 |

更新命令在更新前后检查状态。更新后若状态异常或原先同步的管理员组件消失，跳过自动重启并提示处理。清单不会自动提权、重建任务或覆盖受保护副本。

普通卸载和 `-p` 卸载均要求状态为 `Absent`。请先备份配置，关闭管理员运行。若仍有残留，使用 Argus 的“清理系统组件”，保留用户数据，再退出并复查。检查范围限于当前账户的 Argus 管理员任务和运行目录，其他系统级功能需要在应用内单独管理。

## 添加新应用

1. 在 `bucket/` 下新建 `<app>.json`，例如 `bucket/hello.json`：

```json
{
    "version": "1.0.0",
    "description": "My first Scoop app",
    "homepage": "https://example.com",
    "url": "https://example.com/hello-1.0.0.zip",
    "hash": "sha256:...",
    "bin": "hello.exe",
    "checkver": "github",
    "autoupdate": {
        "url": "https://example.com/hello-$version.zip"
    }
}
```

2. 校验 JSON 与 Scoop 解析：

```powershell
scoop info aiclu/hello
```

3. 提交：

```bash
git add bucket/hello.json
git commit -m "hello: Add version 1.0.0"
```
