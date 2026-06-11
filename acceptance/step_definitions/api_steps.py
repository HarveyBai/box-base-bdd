import json

from behave import given, then, when


# ===== 登录接口 =====


@given("我准备访问登录接口")
def step_impl(context):
    context.url = f"{context.base_url}/api/v1/users/login"


@when('我提交邮箱 "{email}" 和密码 "{password}"')
def step_impl(context, email, password):
    payload = {"email": email, "password": password}
    context.response = context.session.post(context.url, json=payload)


# ===== 注册接口 =====


@given("我准备访问注册接口")
def step_impl(context):
    context.url = f"{context.base_url}/api/v1/users/register"


@when('我提交注册信息邮箱 "{email}" 用户名 "{username}" 密码 "{password}"')
def step_impl(context, email, username, password):
    payload = {"email": email, "username": username, "password": password}
    context.response = context.session.post(context.url, json=payload)


# ===== 找回密码接口 =====


@given("我准备访问找回密码接口")
def step_impl(context):
    context.url = f"{context.base_url}/api/v1/users/forgot-password"


@when('我提交邮箱 "{email}"')
def step_impl(context, email):
    payload = {"email": email}
    context.response = context.session.post(context.url, json=payload)


# ===== 通用 Then 断言 =====


@then("系统应返回状态码 {status_code:d}")
def step_impl(context, status_code):
    assert (
        context.response.status_code == status_code
    ), f"期望 {status_code}, 实际得到 {context.response.status_code}, 响应体: {context.response.text}"


@then('响应体中必须包含 "{field}" 字段')
def step_impl(context, field):
    data = context.response.json()
    assert field in data, f"响应体中缺少字段: {field}"


@then('响应体中必须包含 "{field}" 字段且值为 {expected_value}')
def step_impl(context, field, expected_value):
    data = context.response.json()
    actual = data.get(field)
    # 尝试类型转换以匹配 expected_value
    if isinstance(expected_value, str) and expected_value.isdigit():
        expected_value = int(expected_value)
    assert actual == expected_value, f"字段 {field} 值不匹配: 期望 {expected_value}, 实际 {actual}"


@then('响应体必须符合统一的 "{schema_name}" 结构')
def step_impl(context, schema_name):
    data = context.response.json()
    assert "error" in data, "缺少统一的 error 外层"
    assert "code" in data["error"] and "message" in data["error"], "error 内部缺少 code 或 message"


@then('错误信息中 "code" 应为 "{error_code}"')
def step_impl(context, error_code):
    data = context.response.json()
    assert (
        data["error"]["code"] == error_code
    ), f"错误码不匹配，实际: {data['error']['code']}"
