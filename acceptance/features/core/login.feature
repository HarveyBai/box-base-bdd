Feature: 用户登录业务流程
  作为系统裁判
  我需要验证登录接口的业务逻辑正确性

  Scenario: 使用正确的凭证成功登录
    Given 我准备访问登录接口
    When 我提交邮箱 "test@test.com" 和密码 "Password123"
    Then 系统应返回状态码 200
    And 响应体中必须包含 "token" 字段
    And 响应体中必须包含 "expires_in" 字段且值为 3600

  Scenario: 使用错误的密码登录失败
    Given 我准备访问登录接口
    When 我提交邮箱 "test@test.com" 和密码 "WrongPassword"
    Then 系统应返回状态码 401
    And 响应体必须符合统一的 "ErrorResponse" 结构
    And 错误信息中 "code" 应为 "INVALID_CREDENTIALS"

  Scenario: 使用未注册的邮箱登录失败
    Given 我准备访问登录接口
    When 我提交邮箱 "notexist@test.com" 和密码 "Password123"
    Then 系统应返回状态码 401
    And 响应体必须符合统一的 "ErrorResponse" 结构
    And 错误信息中 "code" 应为 "INVALID_CREDENTIALS"
