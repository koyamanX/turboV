# NSX ビルド・検証スクリプト（`turboV`）

このディレクトリには、`nsxc` コンパイラ（組み込みプリプロセッサを含む）と Verilator・`/tmp` 配下のホストツールチェーンを用いて `turboV` をビルド・検証するためのスクリプトをまとめています。サードパーティ製 `.deb`・ソース・中間生成物はすべて `/tmp/` 配下で扱います。

## スクリプト一覧

- `install_host_tools.sh`
  - ホスト側 `apt` パッケージ（`--install-apt` で自動導入可）を確認し、ユーザー空間の `binutils-riscv64-linux-gnu` / `nlohmann-json3-dev` ヘッダ（`/tmp/host-tools/root`）、RV32 ツールチェーンラッパ（`/tmp/bin`, `/tmp/rv32-bin`）をセットアップします。
- CMake ビルド（`CMakeLists.txt`）
  - 各 `.nsx` モジュールを `nsxc --check` で個別検査した上で、`nsxc --target synth` で `build/src/turboV.sv`、`nsxc --target sim` で `build/simulator/turboVSim.sv` を直接生成し、Verilator でシミュレータを構築します。
- `run_tests.sh`
  - `build/` で CMake 構成・ビルド・`make install`（`build/Debug`）を実行し、`ctest --output-on-failure -j8` で全 53 テストを実行します。

## 実行例

```bash
# 1. ホストツール・nlohmann-json のセットアップ（必要時のみ --install-apt）
./scripts/nsx/install_host_tools.sh --install-apt

# 2. ビルド・インストール・全 CTest 実行
./scripts/nsx/run_tests.sh
```
