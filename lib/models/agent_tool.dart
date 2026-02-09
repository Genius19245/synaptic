/// Enumeration of available AI agent tools
enum AgentTool {
  topicNameGenerator,
  notesGenerator,
  mindMapGenerator,
  brainDumpGenerator,
  flashcardsGenerator,
  realLifeExamples,
  testGenerator,
  testGrader,
  urlExtractor,
  pdfExtractor,
  textExtractor,
  webSearch,
}

/// Tool definition for agentic AI
class ToolDefinition {
  final AgentTool tool;
  final String name;
  final String description;
  final Map<String, dynamic> parameters;

  ToolDefinition({
    required this.tool,
    required this.name,
    required this.description,
    required this.parameters,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'description': description,
        'parameters': parameters,
      };
}
