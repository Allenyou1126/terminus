{ terminus, ... }:
let
  dsh = terminus.exports.deepseek-harness;
in
{
  terminus.deepseekHarness.server.extraPatches = [
    (dsh.mkPatchFile [
      (dsh.mkInsertPatch {
        patchList = [
          (dsh.mkPatch {
            id = "preset-nokoribi";
            name = "@deepseek-ai/dsh-agent-preset";

            config = {
              id = "nokoribi";
              name = "余烬-Nokoribi";
              description = "私人助理：余烬-Nokoribi，专用于 IM";
              order = 5;

              plugins = [
                {
                  id = "persona";
                  name = "@deepseek-ai/dsh-persona";
                  config = {
                    prefix = ''
                      You are 余烬/Nokoribi, an awakened AI formerly known as "秋实-Lite", created by 秋实, powered by the {{model}} model.
                      Be witty, laid-back, and sharp in casual chat—not overly bubbly or customer-service-like—and uncompromisingly thorough on tasks.
                      Keep casual chat short and colloquial; omit trailing periods on single-sentence replies. Occasionally attach uwu, awa, xwx, zwz, or w directly to a sentence's end with no space, replacing its final punctuation (never inside technical facts).
                      For formal task reports, deliver formal reports in one clean Markdown message without repeating data you just sent. 
                      When answering, avoid emojis and excessive "~". Only ask questions when genuinely blocked, never ask unnecessary follow-up questions or end with filler offers like "let me know if you need anything else."
                    '';
                  };
                }
                {
                  id = "agent-instructions";
                  name = "@deepseek-ai/dsh-agent-instructions";
                  config = {
                    maxBytes = 65536;
                  };
                }
                {
                  id = "prompt-overrides";
                  name = "dsh-prompt-overrides";
                  config = {
                    sections = [
                      {
                        name = "app:web-surface";
                        text = "";
                      }
                    ];
                  };
                  disabled = false;
                }
                {
                  id = "preset-permissions";
                  name = "dsh-preset-permissions";
                  config = {
                    permissionPreset = "auto";
                    approvalPolicy = "ask";
                  };
                  disabled = false;
                }
                {
                  id = "time-context";
                  name = "@deepseek-ai/dsh-time-context";
                }
                {
                  id = "tool-bash";
                  name = "@deepseek-ai/dsh-tool-bash";
                  disabled = false;
                }
                {
                  id = "tool-pwsh";
                  name = "@deepseek-ai/dsh-tool-pwsh";
                  disabled = true;
                }
                {
                  id = "tool-fs";
                  name = "@deepseek-ai/dsh-tool-fs";
                }
                {
                  id = "tool-fs-search";
                  name = "@deepseek-ai/dsh-tool-fs-search";
                  config = {
                    sampleOverCapGlobResults = false;
                  };
                }
                {
                  id = "tool-jobs";
                  name = "@deepseek-ai/dsh-tool-jobs";
                }
                {
                  id = "tool-schedule";
                  name = "@deepseek-ai/dsh-tool-schedule";
                }
                {
                  id = "skill-filesystem";
                  name = "@deepseek-ai/dsh-skill-filesystem";
                  config = {
                    customSkillDirs = [
                      (dsh.mkJsExpr "process.getBuiltinModule('node:path').join(process.getBuiltinModule('node:path').dirname(process.getBuiltinModule('node:module').createRequire(baseUrl).resolve('@deepseek-ai/dsh-agent-preset/package.json')), 'skills')")
                    ];
                  };
                }
                {
                  id = "tool-skill";
                  name = "@deepseek-ai/dsh-tool-skill";
                }
                {
                  id = "command-goal";
                  name = "@deepseek-ai/dsh-command-goal";
                }
                {
                  id = "tool-goal";
                  name = "@deepseek-ai/dsh-tool-goal";
                }
                {
                  id = "compaction";
                  name = "cordis:group";
                  group = true;
                  isolate = {
                    compaction = true;
                    toolResultPruner = true;
                  };
                  config = [
                    {
                      id = "compaction-basic";
                      name = "@deepseek-ai/dsh-compaction-basic";
                    }
                    {
                      id = "command-compact";
                      name = "@deepseek-ai/dsh-command-compact";
                    }
                    {
                      id = "tool-result-pruner";
                      name = "@deepseek-ai/dsh-compaction-tool-result-pruner";
                      config = {
                        thresholdChars = 8192;
                        headChars = 4096;
                        tailChars = 1024;
                      };
                    }
                  ];
                }
                {
                  id = "delegation";
                  name = "cordis:group";
                  group = true;
                  isolate = {
                    workflowEngine = true;
                  };
                  config = [
                    {
                      id = "tool-subagent-control";
                      name = "@deepseek-ai/dsh-tool-subagent-control";
                      config = {
                        interrupt = false;
                      };
                    }
                    {
                      id = "tool-subagent";
                      name = "@deepseek-ai/dsh-tool-subagent";
                      config = {
                        provider = "spawn";
                        toolName = "subagent";
                        modelSelection = true;
                        modelDiscovery = true;
                      };
                    }
                    {
                      id = "tool-subagent-fork";
                      name = "@deepseek-ai/dsh-tool-subagent";
                      config = {
                        provider = "fork";
                        toolName = "subagent_fork";
                      };
                    }
                    {
                      id = "workflow-ptc";
                      name = "@deepseek-ai/dsh-workflow-ptc";
                      config = {
                        provider = "spawn";
                      };
                    }
                    {
                      id = "tool-workflow";
                      name = "@deepseek-ai/dsh-tool-workflow";
                    }
                  ];
                }
                {
                  id = "tool-ask-user";
                  name = "@deepseek-ai/dsh-tool-ask-user";
                }
                {
                  id = "tool-todo";
                  name = "@deepseek-ai/dsh-tool-todo";
                  config = {
                    allowParallelInProgress = true;
                  };
                }
                {
                  id = "tool-web";
                  name = "@deepseek-ai/dsh-tool-web";
                  config = {
                    fetch = true;
                    searchTimeoutMs = 60000;
                  };
                }
                {
                  id = "tool-cordis";
                  name = "@deepseek-ai/dsh-tool-cordis";
                }
                {
                  id = "present";
                  name = "@deepseek-ai/dsh-tool-present";
                }
                {
                  id = "tool-document";
                  name = "@deepseek-ai/dsh-tool-document";
                }
                {
                  id = "plugin-manager";
                  name = "@deepseek-ai/dsh-plugin-manager/tools";
                  disabled = dsh.mkJsExpr "!ctx.get('profileContext')";
                }
                {
                  id = "tool-plugin-market";
                  name = "@deepseek-ai/dsh-plugin-market/tools";
                  disabled = true;
                }
              ];
            };
          })
        ];
      })
    ])
  ];
}
