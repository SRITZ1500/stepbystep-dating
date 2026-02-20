import { BedrockAgentClient, CreateAgentCommand, CreateAgentActionGroupCommand } from '@aws-sdk/client-bedrock-agent';
import { BedrockRuntimeClient, ConverseCommand } from '@aws-sdk/client-bedrock-runtime';

export interface NovaAgentConfig {
  agentName: string;
  modelId: string;
  region: string;
  roleArn: string;
}

export class NovaAgentOrchestrator {
  private agentClient: BedrockAgentClient;
  private runtimeClient: BedrockRuntimeClient;
  private config: NovaAgentConfig;

  constructor(config: NovaAgentConfig) {
    this.config = config;
    this.agentClient = new BedrockAgentClient({ region: config.region });
    this.runtimeClient = new BedrockRuntimeClient({ region: config.region });
  }

  async createAgent(instruction: string): Promise<string> {
    const command = new CreateAgentCommand({
      agentName: this.config.agentName,
      foundationModel: this.config.modelId,
      instruction,
      agentResourceRoleArn: this.config.roleArn,
    });

    const response = await this.agentClient.send(command);
    return response.agent?.agentId || '';
  }

  async createActionGroup(agentId: string, actionGroupName: string, apiSchema: any): Promise<void> {
    const command = new CreateAgentActionGroupCommand({
      agentId,
      agentVersion: 'DRAFT',
      actionGroupName,
      actionGroupExecutor: {
        lambda: process.env.LAMBDA_ARN || '',
      } as any,
      apiSchema: {
        payload: JSON.stringify(apiSchema),
      },
    });

    await this.agentClient.send(command);
  }

  async converse(messages: any[]): Promise<string> {
    const command = new ConverseCommand({
      modelId: this.config.modelId,
      messages,
    });

    const response = await this.runtimeClient.send(command);
    return response.output?.message?.content?.[0]?.text || '';
  }
}
