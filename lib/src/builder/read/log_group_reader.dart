// Copyright (C) 2026 Fiber
//
// All rights reserved. This script, including its code and logic, is the
// exclusive property of Fiber. Redistribution, reproduction,
// or modification of any part of this script is strictly prohibited
// without prior written permission from Fiber.
//
// Conditions of use:
// - The code may not be copied, duplicated, or used, in whole or in part,
//   for any purpose without explicit authorization.
// - Redistribution of this code, with or without modification, is not
//   permitted unless expressly agreed upon by Fiber.
// - The name "Fiber" and any associated branding, logos, or
//   trademarks may not be used to endorse or promote derived products
//   or services without prior written approval.
//
// Disclaimer:
// THIS SCRIPT AND ITS CODE ARE PROVIDED "AS IS" WITHOUT WARRANTY OF ANY KIND,
// EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE, OR NON-INFRINGEMENT. IN NO EVENT SHALL
// Fiber BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL,
// EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING BUT NOT LIMITED TO LOSS OF USE,
// DATA, PROFITS, OR BUSINESS INTERRUPTION) ARISING OUT OF OR RELATED TO THE USE
// OR INABILITY TO USE THIS SCRIPT, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
//
// Unauthorized copying or reproduction of this script, in whole or in part,
// is a violation of applicable intellectual property laws and will result
// in legal action.

import 'package:analyzer/dart/constant/value.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:fiber_log/src/builder/read/log_group_names.dart';
import 'package:fiber_log/src/builder/spec/log_group_spec.dart';
import 'package:source_gen/source_gen.dart';

/// Whether [value] is an instance of the annotation [name] of fiber_log.
bool isLogAnnotation({required DartObject? value, required String name}) {
  final element = value?.type?.element;
  return element != null && element.name == name && '${element.library?.uri}'.startsWith('package:fiber_log/');
}

/// The `@Log` annotation of [element], or null.
DartObject? logGroupAnnotationOf(Element element) {
  for (final annotation in element.metadata.annotations) {
    final value = annotation.computeConstantValue();
    if (isLogAnnotation(value: value, name: 'Log')) return value;
  }
  return null;
}

/// The group of [element], annotated with [annotation].
LogGroupSpec readLogGroup({required InterfaceElement element, required DartObject annotation}) {
  final className = element.name!;
  if (element is! ClassElement) {
    throw InvalidGenerationSourceError(
      '@Log annotates a class, and $className is not one: declare '
      'abstract final class $className.',
      element: element,
    );
  }
  if (!element.isAbstract || !element.isFinal) {
    throw InvalidGenerationSourceError(
      '$className is not abstract final: declare abstract final class '
      '$className, so that only its generated part writes its messages.',
      element: element,
    );
  }
  if (element.typeParameters.isNotEmpty) {
    throw InvalidGenerationSourceError(
      '$className is generic: a group of log messages takes no type '
      'parameter.',
      element: element,
    );
  }
  final tag = annotation.getField('tag')!.toStringValue()!;
  if (tag.trim().isEmpty) {
    throw InvalidGenerationSourceError(
      '$className has an empty tag: give @Log the tag of its '
      "entries, such as tag: 'tasks'.",
      element: element,
    );
  }
  if (!isLogName(tag)) {
    throw InvalidGenerationSourceError(
      "The tag '$tag' of $className is not in snake_case: write it in "
      "lowercase letters, digits and underscores, starting with a letter, such as tag: '${_suggestion(tag)}'. "
      'Its getter on log is written in lowerCamelCase.',
      element: element,
    );
  }
  final name = annotation.getField('name')?.toStringValue();
  if (name != null && !isLogName(name)) {
    throw InvalidGenerationSourceError(
      "The name '$name' of $className is not in snake_case: write it in "
      "lowercase letters, digits and underscores, starting with a letter, such as name: '${_suggestion(name)}'. "
      'Its getter on log is written in lowerCamelCase.',
      element: element,
    );
  }
  final getter = _getterOf(className: className, tag: tag, name: name, element: element);
  _refuseOtherMembers(element);
  return LogGroupSpec(
    className: className,
    tag: tag,
    getter: getter,
    messages: <LogMessageSpec>[
      for (final method in element.methods)
        if (!method.isStatic) _message(className: className, method: method),
    ],
  );
}

String _getterOf({required String className, required String tag, required String? name, required Element element}) {
  final getter = getterOfTag(name ?? tag);
  if (!isGetterName(getter)) {
    throw InvalidGenerationSourceError(
      '$className would be log.$getter, which is a reserved word of Dart: give '
      "@Log a name, such as name: '${snakeCaseOf(className)}'.",
      element: element,
    );
  }
  if (logWriterMembers.contains(getter)) {
    throw InvalidGenerationSourceError(
      '$className would be log.$getter, which LogWriter already has: give '
      "@Log another name, such as name: '${snakeCaseOf(getter)}_logs'.",
      element: element,
    );
  }
  return getter;
}

/// [text] in snake_case, or `tasks` when nothing of it is left.
String _suggestion(String text) {
  final snake = snakeCaseOf(text);
  return isLogName(snake) ? snake : 'tasks';
}

void _refuseOtherMembers(ClassElement element) {
  final className = element.name!;
  final members = <ExecutableElement>[
    ...element.getters,
    ...element.setters,
    for (final method in element.methods)
      if (!method.isAbstract) method,
  ];
  for (final member in members) {
    if (member.isStatic) continue;
    throw InvalidGenerationSourceError(
      '$className declares ${member.displayName}, which is not a log '
      'message: a group holds only abstract methods with a severity, such '
      "as @InfoLog('Task removed.') void removed({required String id});.",
      element: member,
    );
  }
}

LogMessageSpec _message({required String className, required MethodElement method}) {
  final name = '$className.${method.name}';
  if (LogMessageLevel.writeMethods.contains(method.name)) {
    throw InvalidGenerationSourceError(
      '$name has the name of a method of LogGroupWriter, which writes the '
      'messages of the group: give it another name.',
      element: method,
    );
  }
  final levels = <LogMessageLevel>[];
  String? template;
  for (final annotation in method.metadata.annotations) {
    final value = annotation.computeConstantValue();
    final type = value?.type?.element;
    if (type == null || !'${type.library?.uri}'.startsWith('package:fiber_log/')) {
      continue;
    }
    final level = LogMessageLevel.ofAnnotation(type.name!);
    if (level == null) continue;
    levels.add(level);
    template = ConstantReader(value).read('template').stringValue;
  }
  if (levels.isEmpty) {
    throw InvalidGenerationSourceError(
      '$name has no severity: annotate it with one of '
      '${LogMessageLevel.annotations}, and its text.',
      element: method,
    );
  }
  if (levels.length > 1) {
    throw InvalidGenerationSourceError(
      '$name has ${levels.length} severities, '
      '${levels.map((level) => '@${level.annotation}').join(' and ')}: keep '
      'one.',
      element: method,
    );
  }
  final level = levels.single;
  if (method.returnType is! VoidType) {
    throw InvalidGenerationSourceError(
      '$name returns ${method.returnType.getDisplayString()}: a log message '
      'returns void.',
      element: method,
    );
  }
  if (method.typeParameters.isNotEmpty) {
    throw InvalidGenerationSourceError('$name is generic: a log message takes no type parameter.', element: method);
  }
  if (template == null || template.trim().isEmpty) {
    throw InvalidGenerationSourceError(
      '$name has an empty text: write what happened, such as '
      "@${level.annotation}('{count} tasks loaded.').",
      element: method,
    );
  }
  final parameters = <LogParameterSpec>[
    for (final parameter in method.formalParameters) _parameter(name: name, level: level, parameter: parameter),
  ];
  for (final match in logPlaceholder.allMatches(template)) {
    final placeholder = match[1]!;
    final parameter = parameters.where((parameter) => parameter.name == placeholder).firstOrNull;
    if (parameter == null) {
      throw InvalidGenerationSourceError(
        'The text of $name shows {$placeholder}, which is not one of its '
        'parameters: add the named parameter $placeholder, or change the '
        'text.',
        element: method,
      );
    }
    if (parameter.role != LogParameterRole.data) {
      throw InvalidGenerationSourceError(
        'The text of $name shows {$placeholder}, which the entry keeps '
        'apart as its ${parameter.name}: show a parameter of its data '
        'instead.',
        element: method,
      );
    }
  }
  return LogMessageSpec(name: method.name!, level: level, template: template, parameters: parameters);
}

LogParameterSpec _parameter({
  required String name,
  required LogMessageLevel level,
  required FormalParameterElement parameter,
}) {
  final parameterName = parameter.name!;
  if (!parameter.isNamed) {
    throw InvalidGenerationSourceError(
      '$name takes $parameterName by position: make it named, as in '
      '{required ${parameter.type.getDisplayString()} $parameterName}.',
      element: parameter,
    );
  }
  final role = switch (parameterName) {
    'error' => LogParameterRole.error,
    'stackTrace' => LogParameterRole.stackTrace,
    _ => LogParameterRole.data,
  };
  final type = parameter.type;
  final isNullable = type.nullabilitySuffix == NullabilitySuffix.question;
  if (role != LogParameterRole.data) {
    _checkReserved(name: name, level: level, parameter: parameter);
  }
  final shape = role == LogParameterRole.data ? _shapeOf(type) : LogValueShape.plain;
  if (shape == null) {
    throw InvalidGenerationSourceError(
      '$name takes $parameterName, a ${type.getDisplayString()}, which an '
      'entry cannot keep in its data: use a String, an int, a double, a '
      'num, a bool, an enum, a DateTime, a Duration, an extension type of '
      'one of them, a List of one of them, or one of them nullable.',
      element: parameter,
    );
  }
  return LogParameterSpec(
    name: parameterName,
    role: role,
    shape: shape,
    isNullable: isNullable,
    isRequired: parameter.isRequiredNamed,
    defaultCode: parameter.defaultValueCode,
  );
}

void _checkReserved({required String name, required LogMessageLevel level, required FormalParameterElement parameter}) {
  final parameterName = parameter.name!;
  if (!level.isTakingError) {
    throw InvalidGenerationSourceError(
      '$name is @${level.annotation} and takes $parameterName: only a '
      '@WarningLog, an @ErrorLog or a @FatalLog message takes an error and '
      'its stackTrace. Raise its severity, or rename the parameter to keep '
      'it in the data.',
      element: parameter,
    );
  }
  final type = parameter.type;
  final isNullable = type.nullabilitySuffix == NullabilitySuffix.question;
  final expected = parameterName == 'error' ? 'Object?' : 'StackTrace?';
  final article = parameterName == 'error' ? 'an' : 'a';
  final isExpected = parameterName == 'error'
      ? type.isDartCoreObject && isNullable
      : _isDartCore(type: type, name: 'StackTrace') && isNullable;
  if (!isExpected) {
    final written = type.getDisplayString();
    if ('$written?' == expected) {
      throw InvalidGenerationSourceError(
        '$name takes $parameterName as ${_withArticle(written)}, which may not '
        'be null: $parameterName is the one the entry keeps apart, '
        '$article $expected, null when there is none. Declare it $expected '
        '$parameterName.',
        element: parameter,
      );
    }
    throw InvalidGenerationSourceError(
      '$name takes $parameterName as ${_withArticle(written)}: '
      '$parameterName is the one the entry keeps apart, $article $expected. '
      'Declare it $expected $parameterName, or rename the parameter to keep '
      'it in the data, such as reason.',
      element: parameter,
    );
  }
}

/// [type] after `a`, or `an` when it starts with a vowel: `an Object`, `a
/// String?`.
String _withArticle(String type) => '${'AEIOUaeiou'.contains(type.isEmpty ? 'x' : type[0]) ? 'an' : 'a'} $type';

/// How the text shows a value of [declared], or null when an entry cannot keep
/// it. An extension type is read as the type it wraps, which the entry
/// keeps.
LogValueShape? _shapeOf(DartType declared) {
  final type = declared.extensionTypeErasure;
  if (_isValue(type)) {
    return _isEnum(type) ? LogValueShape.enumValue : LogValueShape.plain;
  }
  if (type is InterfaceType && type.isDartCoreList && type.typeArguments.length == 1) {
    final item = type.typeArguments.single;
    if (!_isValue(item)) return null;
    if (!_isEnum(item)) return LogValueShape.list;
    return item.nullabilitySuffix == NullabilitySuffix.question
        ? LogValueShape.nullableEnumList
        : LogValueShape.enumList;
  }
  return null;
}

bool _isValue(DartType type) =>
    type.isDartCoreString ||
    type.isDartCoreInt ||
    type.isDartCoreDouble ||
    type.isDartCoreNum ||
    type.isDartCoreBool ||
    _isEnum(type) ||
    _isDartCore(type: type, name: 'DateTime') ||
    _isDartCore(type: type, name: 'Duration');

bool _isEnum(DartType type) => type is InterfaceType && type.element is EnumElement;

bool _isDartCore({required DartType type, required String name}) =>
    type is InterfaceType && type.element.name == name && type.element.library.isDartCore;
