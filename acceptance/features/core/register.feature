Feature: 用户注册业务流程
  作为系统裁判
  我需要验证注册接口的业务逻辑正确性

  Scenario: 使用合法参数成功注册
    Given 我准备访问注册接口
    When 我提交注册信息邮箱 "newuser@test.com" 用户名 "newuser" 密码 "Password123"
    Then 系统应返回状态码 201
    And 响应体中必须包含 "id" 字段

  Scenario: 密码强度不足时注册失败
    Given 我准备访问注册接口
    When 我提交注册信息邮箱 "weak@test.com" 用户名 "weakuser" 密码 "short"
    Then 系统应返回状态码 400
    And 响应体必须符合统一的 "ErrorResponse" 结构
