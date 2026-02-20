import { BedrockAgentClient, CreateAgentCommand, CreateAgentActionGroupCommand } from '@aws-sdk/client-bedrock-agent';
import { BedrockRuntimeClient, ConverseCommand } from '@aws-sdk/client-bedrock-runtime';
export class NovaAgentOrchestrator {
    agentClient;
    runtimeClient;
    config;
    constructor(config) {
        this.config = config;
        this.agentClient = new BedrockAgentClient({ region: config.region });
        this.runtimeClient = new BedrockRuntimeClient({ region: config.region });
    }
    async createAgent(instruction) {
        const command = new CreateAgentCommand({
            agentName: this.config.agentName,
            foundationModel: this.config.modelId,
            instruction,
            agentResourceRoleArn: this.config.roleArn,
        });
        const response = await this.agentClient.send(command);
        return response.agent?.agentId || '';
    }
    async createActionGroup(agentId, actionGroupName, apiSchema) {
        const command = new CreateAgentActionGroupCommand({
            agentId,
            agentVersion: 'DRAFT',
            actionGroupName,
            actionGroupExecutor: {
                lambda: process.env.LAMBDA_ARN || '',
            },
            apiSchema: {
                payload: JSON.stringify(apiSchema),
            },
        });
        await this.agentClient.send(command);
    }
    async converse(messages) {
        const command = new ConverseCommand({
            modelId: this.config.modelId,
            messages,
        });
        const response = await this.runtimeClient.send(command);
        return response.output?.message?.content?.[0]?.text || '';
    }
}
