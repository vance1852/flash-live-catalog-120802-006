#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
case "${1:-}" in
    sim)
        capture=${2:?缺少采样记录名}
        input="captures/$capture.hex"
        test -f "$input"
        mkdir -p out
        iverilog -g2005 -s replay -o out/replay.vvp lab/fixture_sampler.v lab/replay.v
        vvp out/replay.vvp "+source=$input" "+points=$(wc -l < "$input")" "+wave=out/$capture.vcd" > "out/$capture.tsv"
        test -s "out/$capture.vcd"
        printf '波形 %s，记录 %s\n' "out/$capture.vcd" "out/$capture.tsv"
        ;;
    synth)
        mkdir -p out
        yosys -Q -T -l out/synthesis.log -q -p 'read_verilog lab/fixture_sampler.v; hierarchy -check -top fixture_sampler; proc; select -assert-none t:$dlatch t:$adlatch; synth -top fixture_sampler; check -assert; stat; write_json out/sampler.json'
        test -s out/sampler.json
        printf '采样探针网表 %s\n' out/sampler.json
        ;;
    *)
        printf '用法 sh lab/bench.sh sim <采样记录名> 或 sh lab/bench.sh synth\n' >&2
        exit 2
        ;;
esac
