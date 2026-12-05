import 'package:flutter/material.dart';

import 'widgets/documento_legal_page.dart';

class TermosDeUsoPage extends StatelessWidget {
  const TermosDeUsoPage({super.key, this.secaoInicial});

  /// Trecho do título da seção que deve abrir já expandida (ex.:
  /// [secaoResponsabilidade]).
  final String? secaoInicial;

  /// Seção sobre o papel da plataforma e a responsabilidade pelo serviço.
  static const String secaoResponsabilidade = 'responsabilidade pelo serviço';

  static const String _conteudo = '''
# TERMOS DE USO – CONSERTA JÁ

**Última atualização:** 05/12/2026

## 1. SOBRE O CONSERTA JÁ

O **Conserta Já** é uma plataforma digital de integração entre clientes e profissionais especializados em serviços de manutenção, reparo, afiação, conserto e atividades relacionadas.

A plataforma tem como objetivo facilitar a localização de profissionais, especialmente aqueles que atuam em ocupações tradicionais e que possuem menor presença no mercado digital, permitindo que clientes encontrem prestadores de serviços de acordo com sua localização, categoria de serviço, disponibilidade, avaliações e demais informações apresentadas no aplicativo.

Entre os profissionais que podem utilizar a plataforma estão paneleiros, afiadores, eletricistas, encanadores, marceneiros, sapateiros, costureiras, técnicos e outros prestadores de serviços cadastrados.

O Conserta Já atua exclusivamente como uma **plataforma de conexão entre clientes e profissionais** (uma "ponte"), disponibilizando ferramentas para busca, comunicação, agendamento, acompanhamento, pagamento, avaliação e histórico dos serviços. O Conserta Já **não presta** os serviços de manutenção ou reparo anunciados.

## 2. ACEITAÇÃO DOS TERMOS

Ao criar uma conta, acessar ou utilizar o Conserta Já, o usuário declara que leu, compreendeu e concorda com estes Termos de Uso e com a Política de Privacidade.

Caso o usuário não concorde com qualquer disposição destes termos, deverá deixar de utilizar a plataforma e poderá solicitar a desativação de sua conta, observadas as condições aplicáveis aos serviços ou transações que ainda estejam em andamento.

O uso da plataforma implica a aceitação das regras, procedimentos e limitações apresentados neste documento.

## 3. TIPOS DE USUÁRIOS

A plataforma poderá ser utilizada pelas seguintes categorias:

### 3.1. Cliente

É a pessoa que utiliza o Conserta Já para procurar, contratar e acompanhar serviços de manutenção ou reparo.

O Cliente poderá:

* realizar buscas por profissionais;
* utilizar filtros de localização, avaliação, preço e demais critérios disponíveis;
* visualizar perfis profissionais;
* solicitar serviços;
* negociar detalhes do atendimento;
* utilizar o chat;
* realizar pagamentos;
* solicitar reembolso nos casos previstos nestes termos;
* consultar seu histórico;
* avaliar os serviços realizados.

### 3.2. Profissional

É o prestador de serviços cadastrado na plataforma para oferecer serviços aos Clientes.

O Profissional poderá:

* criar seu perfil profissional;
* informar suas áreas de atuação;
* apresentar serviços e portfólio;
* informar sua disponibilidade;
* receber solicitações;
* aceitar ou recusar serviços;
* negociar detalhes com o Cliente;
* utilizar o chat;
* atualizar o andamento do serviço;
* registrar a conclusão do serviço;
* receber pagamentos;
* consultar seu histórico;
* receber avaliações.

O cadastro profissional estará sujeito aos procedimentos de validação e aprovação definidos pela plataforma.

### 3.3. Administrador

É o responsável pela administração e gerenciamento do funcionamento da plataforma.

Compete ao Administrador, entre outras funções:

* gerenciar usuários;
* analisar e validar cadastros profissionais;
* bloquear ou inativar contas quando necessário;
* gerenciar empresas parceiras;
* acompanhar indicadores da plataforma;
* administrar categorias e parâmetros do sistema;
* analisar solicitações de reembolso;
* atuar na manutenção e segurança operacional da plataforma.

## 4. IDADE MÍNIMA E CAPACIDADE

Para criar uma conta, o usuário deve ter pelo menos **18 anos** e capacidade civil para contratar serviços, ou estar devidamente representado ou assistido por seus responsáveis legais.

Contas de pessoa jurídica (CNPJ) devem ser criadas e utilizadas por quem tenha poderes para representar a empresa.

Contas criadas em desacordo com esta regra poderão ser suspensas ou inativadas.

## 5. CADASTRO E CONTA DO USUÁRIO

Para utilizar determinadas funcionalidades, o usuário deverá realizar seu cadastro e fornecer informações verdadeiras, completas e atualizadas.

Durante o cadastro poderão ser solicitados dados como:

* nome;
* CPF ou CNPJ;
* e-mail;
* telefone;
* senha;
* endereço;
* tipo de conta;
* área de atuação, no caso de profissionais;
* demais informações necessárias ao funcionamento da plataforma.

O usuário deverá escolher corretamente o tipo de conta correspondente à sua utilização da plataforma.

O sistema poderá realizar validações de formato, autenticidade e unicidade dos dados informados. O cadastro de um CPF ou CNPJ inválido ou já utilizado poderá ser recusado.

A conta é pessoal e intransferível. As credenciais de acesso deverão ser mantidas em segurança pelo próprio usuário, que será responsável por não compartilhá-las com terceiros e por toda atividade realizada com elas.

## 6. VERIFICAÇÃO DO PROFISSIONAL

Para aumentar a segurança dos usuários, profissionais poderão ser submetidos a procedimentos de verificação antes de serem autorizados a receber solicitações de serviços.

A verificação poderá envolver:

* documento de identificação;
* selfie ou reconhecimento facial;
* validação de vivacidade;
* CPF ou CNPJ;
* informações profissionais;
* documentos de habilitação;
* consulta a informações cadastrais.

Essa verificação pode utilizar serviços externos de reconhecimento facial, verificação de documentos e consultas cadastrais.

O profissional declara estar ciente de que poderá ser necessário fornecer documentos e realizar procedimentos de identificação para concluir sua aprovação.

O perfil profissional somente poderá ficar disponível para solicitação de serviços após a aprovação exigida pelo sistema.

A plataforma poderá rejeitar ou colocar o cadastro em situação de correção quando forem identificadas inconsistências, documentos inválidos ou informações insuficientes.

A verificação confirma a **identidade** e a regularidade cadastral do profissional. Ela **não atesta** sua competência técnica, a qualidade do seu trabalho nem o resultado de qualquer serviço.

## 7. RESPONSABILIDADE PELAS INFORMAÇÕES

O usuário é responsável pela veracidade e atualização das informações fornecidas à plataforma.

É proibido:

* utilizar informações falsas;
* utilizar documentos pertencentes a terceiros;
* criar contas fraudulentas;
* fornecer informações profissionais falsas;
* tentar burlar os mecanismos de validação;
* utilizar a conta de outro usuário sem autorização.

A identificação de fraude ou tentativa de fraude poderá resultar em bloqueio ou inativação da conta.

## 8. BUSCA E RECOMENDAÇÃO DE PROFISSIONAIS

O Conserta Já disponibiliza ferramentas para que o Cliente encontre profissionais de acordo com critérios disponíveis no aplicativo.

A busca poderá considerar fatores como:

* categoria do serviço;
* localização;
* distância;
* disponibilidade;
* avaliação;
* preço estimado;
* tempo de resposta;
* histórico de utilização;
* serviços realizados.

A plataforma poderá utilizar recursos de geolocalização para calcular a distância entre Cliente e Profissional.

A ordem de exibição e as recomendações de profissionais têm caráter auxiliar e não constituem garantia de qualidade, preço, disponibilidade ou resultado do serviço.

O Cliente permanece responsável pela escolha do profissional que deseja contratar.

## 9. LOCALIZAÇÃO E GEOLOCALIZAÇÃO

O Conserta Já poderá solicitar autorização para utilização da localização do dispositivo do Cliente para facilitar a busca por profissionais próximos.

Caso o Cliente não autorize o acesso à localização, poderá utilizar outras formas de informar sua região, como endereço ou CEP, quando disponíveis.

A localização poderá ser utilizada para calcular e apresentar a distância aproximada entre o Cliente e os profissionais encontrados.

A indisponibilidade do serviço de localização poderá limitar determinadas funcionalidades de busca.

## 10. SOLICITAÇÃO DE SERVIÇOS

O Cliente poderá solicitar um serviço informando os detalhes necessários para que o Profissional compreenda inicialmente o problema.

A solicitação poderá conter:

* categoria do serviço;
* data;
* horário;
* endereço;
* descrição do problema;
* informações técnicas;
* imagens ou outros materiais relacionados ao serviço.

Após o envio, a solicitação poderá permanecer temporariamente como **“Aguardando Confirmação”** até que o Profissional aceite, recuse ou negocie o atendimento.

O envio de uma solicitação não significa, por si só, que o serviço já foi definitivamente contratado.

Solicitações que não forem respondidas dentro do período definido pela plataforma poderão expirar automaticamente.

## 11. NEGOCIAÇÃO ENTRE CLIENTE E PROFISSIONAL

Após uma solicitação válida, Cliente e Profissional poderão utilizar o sistema de comunicação disponibilizado pelo Conserta Já para alinhar detalhes do serviço.

O chat poderá permitir:

* envio de mensagens;
* descrição de problemas;
* esclarecimento de dúvidas;
* envio de imagens;
* envio de vídeos curtos;
* compartilhamento de informações técnicas relacionadas ao serviço.

O histórico das mensagens e arquivos poderá ser mantido associado ao serviço correspondente.

Os usuários deverão utilizar o chat exclusivamente para finalidades relacionadas ao serviço e deverão manter comportamento respeitoso.

É proibido utilizar o chat para ameaças, assédio, fraude, conteúdo ilegal ou qualquer atividade que viole estes Termos de Uso.

## 12. ACEITAÇÃO E EXECUÇÃO DO SERVIÇO

O Profissional poderá aceitar ou recusar uma solicitação recebida.

Quando aceita, o serviço poderá passar para o status **“Agendado”**, permitindo que Cliente e Profissional continuem a comunicação e acompanhem o andamento do atendimento.

Durante a execução, o Profissional poderá atualizar o status do serviço para **“Em Andamento”**.

Após concluir o trabalho, o Profissional poderá registrar a conclusão, adicionar um resumo do serviço realizado e anexar imagens relacionadas ao conserto.

O Cliente deverá confirmar a conclusão do serviço quando estiver de acordo com sua finalização.

## 13. PAPEL DO CONSERTA JÁ E RESPONSABILIDADE PELO SERVIÇO

O Conserta Já é **apenas uma ponte** entre Clientes e Profissionais. A plataforma oferece a tecnologia para que eles se encontrem, conversem, combinem e paguem o serviço, mas **não executa, não supervisiona e não garante** os serviços de manutenção ou reparo realizados pelos Profissionais.

O contrato de prestação de serviço é firmado **diretamente entre o Cliente e o Profissional**. O Conserta Já não é parte desse contrato.

Os Profissionais são independentes: não são empregados, sócios, representantes ou agentes do Conserta Já, e definem por conta própria seus preços, métodos de trabalho, materiais e prazos.

Por isso, **a qualidade, a execução técnica, os materiais utilizados, os prazos combinados, a segurança do trabalho e a garantia do serviço são de responsabilidade exclusiva do Profissional**.

O Conserta Já não se responsabiliza por:

* qualidade ou resultado do serviço prestado;
* danos causados pelo Profissional durante ou após o serviço;
* atrasos, falhas de execução ou insatisfação com o resultado;
* informações, promessas ou orçamentos feitos pelo Profissional;
* acordos feitos fora da plataforma.

A aprovação de um profissional no sistema, sua nota e sua posição nos resultados de busca não constituem garantia sobre o resultado de qualquer serviço.

Questões sobre a execução do serviço devem ser tratadas primeiro entre Cliente e Profissional, pelo chat. O Conserta Já poderá, a seu critério, oferecer apoio e mediação pelos canais de ajuda, sem com isso assumir a responsabilidade pelo serviço.

## 14. CUIDADOS ANTES DE CONTRATAR

Como a escolha do Profissional é do Cliente, recomendamos que, antes de contratar, o Cliente:

* leia o perfil, o portfólio e a descrição dos serviços do Profissional;
* confira as **avaliações** e os comentários de outros clientes;
* verifique o **histórico** de serviços realizados e o tempo de atuação;
* compare profissionais, preços e prazos;
* converse pelo chat, tire dúvidas e combine por escrito o que será feito, o valor e o prazo;
* registre fotos do item ou do local antes do serviço.

A decisão de contratar, com base nessas informações, é do Cliente.

## 15. BENS ENTREGUES AO PROFISSIONAL

Em serviços em que o Cliente entrega um objeto ao Profissional (por exemplo, para conserto, afiação ou ajuste), o Profissional é responsável pela **guarda e conservação** do bem enquanto ele estiver sob seus cuidados, até a devolução ao Cliente.

Recomenda-se que Cliente e Profissional registrem pelo aplicativo, com fotos e descrição, o estado do objeto na entrega e na devolução.

O Conserta Já não é depositário dos bens e não responde por perda, extravio ou dano ocorrido enquanto o objeto estiver com o Profissional.

## 16. PAGAMENTOS

Quando disponibilizado pela plataforma, o pagamento poderá ser realizado por meios eletrônicos, incluindo Pix, cartão de crédito, cartão de débito ou outras modalidades oferecidas.

O processamento é realizado por um serviço externo de pagamento.

O valor cobrado deverá corresponder ao serviço acordado entre Cliente e Profissional, observadas eventuais taxas e comissões aplicáveis.

O pagamento é autorizado no momento do agendamento e fica **retido** pela plataforma. Ele somente é liberado ao Profissional após a confirmação da conclusão do serviço.

O repasse ao Profissional é previsto em até **72 horas após a conclusão do serviço**.

A plataforma poderá aplicar uma comissão sobre o valor do serviço, conforme as condições apresentadas no momento da contratação.

## 17. PAGAMENTOS FORA DA PLATAFORMA

Pagamentos, acordos ou contratações feitos **fora do Conserta Já** (dinheiro em mãos, transferência direta, outros aplicativos etc.) não passam pela plataforma.

Nesses casos o usuário não conta com a retenção do pagamento, o reembolso, o comprovante, o histórico nem o suporte do Conserta Já, e assume integralmente os riscos da negociação.

É proibido usar a plataforma apenas para encontrar o Cliente ou o Profissional e desviar a contratação para fora dela com o objetivo de evitar as regras e taxas aplicáveis.

## 18. COMPROVANTES

Após a confirmação de um pagamento, a plataforma poderá gerar um comprovante digital contendo informações como:

* serviço realizado;
* data;
* valor;
* dados relacionados à transação;
* demais informações necessárias ao registro do pagamento.

O comprovante poderá ser disponibilizado no histórico do Cliente e do Profissional e, quando aplicável, enviado ao e-mail cadastrado.

## 19. CANCELAMENTO E RECUSA

O Profissional poderá recusar uma solicitação antes de sua confirmação.

Quando uma solicitação for recusada, o sistema poderá informar o Cliente e, quando aplicável, apresentar alternativas de outros profissionais.

Solicitações não respondidas dentro do prazo definido pelo sistema poderão ser automaticamente expiradas.

Quando o Profissional define um prazo de entrega e o serviço não fica pronto até essa data, o serviço poderá ser cancelado automaticamente, com a devolução do objeto ao Cliente e o estorno do valor pago.

Outras condições de cancelamento poderão ser apresentadas ao usuário durante o processo de solicitação ou negociação do serviço.

## 20. REEMBOLSO

Como o pagamento fica retido até a conclusão, o reembolso existe para proteger o Cliente **quando o serviço não é concluído**. O estorno do valor pago acontece somente nos seguintes casos:

* o serviço não foi concluído até o prazo de entrega definido pelo Profissional;
* o Profissional cancelou ou recusou o serviço depois de o pagamento ter sido autorizado;
* o serviço foi cancelado antes de ser iniciado, conforme as regras de cancelamento apresentadas no aplicativo.

**Não há reembolso** pela plataforma quando o serviço foi concluído, inclusive nos casos de:

* insatisfação com a qualidade, a aparência ou o resultado do serviço;
* diferença entre o resultado e a expectativa do Cliente;
* serviço concluído e confirmado pelo Cliente.

Nessas situações, o Cliente deve tratar diretamente com o Profissional, que é o responsável pelo serviço e por sua garantia, nos termos da legislação aplicável. O Cliente também pode registrar sua experiência na avaliação e, se for o caso, denunciar o Profissional pelos canais do aplicativo.

Pedidos de reembolso são analisados pela administração, que comunicará a decisão ao Cliente. O estorno é feito pelo mesmo meio de pagamento utilizado, no prazo do serviço de pagamento.

## 21. AVALIAÇÕES

Após a conclusão do serviço e realização do pagamento, o Cliente poderá avaliar o Profissional.

A avaliação poderá conter:

* nota de 1 a 5 estrelas;
* comentário opcional.

Cada serviço poderá receber apenas uma avaliação do Cliente correspondente.

A avaliação deverá ser realizada dentro do prazo estabelecido pela plataforma, atualmente previsto em até **5 dias após a conclusão do serviço**.

As avaliações poderão contribuir para os indicadores de reputação exibidos nos perfis profissionais. Avaliações honestas ajudam outros clientes a escolher melhor.

É proibido utilizar avaliações para:

* difamar ou ameaçar usuários;
* divulgar informações pessoais de terceiros;
* praticar discriminação;
* publicar conteúdo ilegal;
* manipular artificialmente a reputação de um usuário.

As avaliações expressam a opinião de quem as escreveu e não do Conserta Já.

## 22. HISTÓRICO DE SERVIÇOS

A plataforma poderá manter registros relacionados aos serviços realizados, incluindo informações sobre:

* Cliente;
* Profissional;
* serviço;
* data;
* horário;
* status;
* pagamento;
* comprovante;
* avaliação;
* demais informações relacionadas à operação.

Os registros operacionais não serão necessariamente excluídos permanentemente, podendo permanecer disponíveis para preservação do histórico da plataforma, conforme as regras do sistema.

## 23. CONDUTA DOS USUÁRIOS

Os usuários comprometem-se a utilizar o Conserta Já de maneira ética, legal e respeitosa.

É proibido utilizar a plataforma para:

1. praticar fraude ou tentativa de fraude;
2. fornecer informações falsas;
3. utilizar documentos falsificados;
4. ameaçar, assediar ou ofender outros usuários;
5. praticar discriminação;
6. enviar conteúdo ilegal;
7. utilizar a plataforma para atividades não relacionadas aos serviços oferecidos;
8. tentar acessar contas ou dados de terceiros;
9. interferir no funcionamento da plataforma;
10. explorar falhas técnicas de maneira indevida;
11. manipular avaliações ou informações de reputação;
12. utilizar informações obtidas na plataforma para finalidades ilícitas.

O descumprimento dessas regras poderá resultar em advertência, suspensão, bloqueio ou inativação da conta.

## 24. RESPONSABILIDADES DO CLIENTE

O Cliente deverá:

* fornecer informações corretas;
* informar corretamente o problema a ser solucionado;
* pesquisar e escolher o Profissional com base nas informações disponíveis (perfil, avaliações, histórico);
* disponibilizar condições adequadas para a realização do serviço;
* respeitar o Profissional;
* realizar os pagamentos devidos;
* utilizar corretamente os mecanismos de solicitação e avaliação;
* comunicar problemas relacionados ao serviço pelos canais disponibilizados.

O Cliente não deverá exigir do Profissional atividades diferentes das acordadas sem nova negociação.

## 25. RESPONSABILIDADES DO PROFISSIONAL

O Profissional deverá:

* manter seus dados atualizados;
* fornecer informações verdadeiras sobre sua experiência e serviços;
* manter sua documentação válida quando exigida;
* cumprir os horários, prazos e serviços aceitos;
* informar alterações relevantes ao Cliente;
* executar os serviços de maneira responsável e segura;
* responder pela qualidade e pela garantia dos serviços que realizar;
* cuidar dos objetos que receber do Cliente até a devolução;
* atualizar corretamente o status dos serviços;
* registrar a conclusão do serviço quando finalizado;
* cumprir as obrigações legais, fiscais e de licenciamento da sua atividade;
* manter comportamento profissional durante a comunicação com Clientes.

O Profissional não poderá utilizar a plataforma para apresentar qualificações, documentos ou experiências falsas.

## 26. DENÚNCIAS, SUPORTE E MEDIAÇÃO

O usuário pode denunciar outro usuário pelo aplicativo (por exemplo, nas informações do contato no chat) em caso de conduta inadequada, fraude ou violação destes termos.

As denúncias são analisadas pela administração, que poderá adotar as medidas previstas nestes termos, como advertência, suspensão ou inativação da conta.

O suporte do Conserta Já pode auxiliar na comunicação entre as partes, mas a análise de uma denúncia ou o apoio em um conflito não transfere ao Conserta Já a responsabilidade pelo serviço prestado.

## 27. BLOQUEIO E INATIVAÇÃO DE CONTAS

O Conserta Já poderá bloquear ou inativar contas que violem estes Termos de Uso ou apresentem riscos à segurança da plataforma e de seus usuários.

O Administrador possui ferramentas para gerenciar contas, incluindo bloqueio, desbloqueio e inativação.

Contas que possuam transações financeiras pendentes poderão estar sujeitas a restrições de inativação até que as operações sejam devidamente resolvidas.

Quando aplicável, o usuário poderá ser notificado sobre a medida adotada e seus motivos.

## 28. EMPRESAS PARCEIRAS

O Conserta Já poderá permitir o cadastro de empresas parceiras para prestação de serviços especializados ou corporativos.

As empresas parceiras estarão sujeitas aos procedimentos de cadastro, validação e gerenciamento definidos pela plataforma, e respondem pelos serviços prestados por seus membros da mesma forma que os demais Profissionais.

O Administrador poderá cadastrar, editar, consultar e desativar empresas parceiras conforme as necessidades operacionais do sistema.

## 29. SERVIÇOS DE TERCEIROS

Algumas funcionalidades do Conserta Já poderão depender de serviços externos, incluindo:

* APIs de geolocalização;
* serviços de processamento de pagamentos;
* serviços de reconhecimento facial;
* serviços de verificação documental;
* serviços de consulta cadastral;
* serviços de envio de e-mails ou notificações.

A disponibilidade dessas funcionalidades poderá depender da operação dos respectivos fornecedores externos.

Falhas, indisponibilidades ou alterações realizadas por esses serviços poderão afetar temporariamente determinadas funcionalidades do Conserta Já.

## 30. COMUNICAÇÕES E NOTIFICAÇÕES

O Conserta Já poderá enviar ao usuário notificações no aplicativo, notificações push e e-mails sobre solicitações, mensagens, pagamentos, pendências da conta e alterações destes termos.

O usuário pode gerenciar as notificações nas configurações do aplicativo e do celular. Desativá-las pode fazer com que avisos importantes sobre seus serviços não sejam recebidos a tempo.

## 31. SEGURANÇA

O Conserta Já deverá adotar medidas técnicas compatíveis com o funcionamento da plataforma para proteger contas e informações contra acessos não autorizados.

As senhas dos usuários deverão ser armazenadas de forma protegida.

O usuário também é responsável pela segurança de seus dispositivos e credenciais de acesso.

Caso identifique utilização não autorizada de sua conta, o usuário deverá comunicar o problema à plataforma assim que possível.

## 32. PRIVACIDADE E DADOS PESSOAIS

A utilização da plataforma poderá envolver o tratamento de dados necessários ao cadastro, autenticação, localização, comunicação, verificação de identidade, execução dos serviços, processamento de pagamentos, avaliações e manutenção dos registros do sistema.

Dados como CPF/CNPJ, endereço, telefone, e-mail, documentos de identificação, informações profissionais, localização e imagens poderão ser utilizados de acordo com as funcionalidades disponibilizadas e as finalidades informadas ao usuário.

As informações sobre o tratamento de dados pessoais estão detalhadas na **Política de Privacidade do Conserta Já**, que faz parte destes Termos de Uso.

## 33. PROPRIEDADE INTELECTUAL

A identidade visual, nome, logotipo, elementos gráficos, código, estrutura, funcionalidades e demais componentes desenvolvidos especificamente para o Conserta Já pertencem aos respectivos titulares dos direitos ou são utilizados conforme as autorizações aplicáveis.

É proibida a reprodução, alteração, distribuição ou utilização indevida desses elementos sem autorização.

Os conteúdos enviados pelos usuários, como fotos, avaliações e informações profissionais, permanecem de responsabilidade de quem os publicou. Ao enviá-los, o usuário autoriza sua exibição na plataforma para as finalidades do serviço.

## 34. LIMITAÇÕES DA PLATAFORMA

O Conserta Já busca facilitar a conexão entre Clientes e Profissionais, mas não garante:

* disponibilidade permanente de profissionais;
* disponibilidade de determinada categoria em determinada região;
* preço específico para um serviço;
* qualidade ou resultado específico de um reparo;
* ausência de problemas durante a execução de um serviço;
* disponibilidade ininterrupta de serviços externos;
* funcionamento ininterrupto da plataforma.

As recomendações apresentadas pelo sistema possuem caráter auxiliar e não substituem a análise e decisão do Cliente.

## 35. ALTERAÇÕES DOS TERMOS

O Conserta Já poderá atualizar estes Termos de Uso para refletir mudanças nas funcionalidades, regras ou funcionamento da plataforma.

Quando houver alterações relevantes, os usuários poderão ser informados por meio dos canais disponíveis no aplicativo.

A continuidade da utilização da plataforma após a atualização poderá representar a aceitação dos novos termos, observadas as regras aplicáveis.

## 36. ENCERRAMENTO DA CONTA

O usuário poderá solicitar o encerramento de sua conta, respeitadas as obrigações e transações que ainda estejam pendentes.

A existência de serviços em andamento, pagamentos ou outras obrigações poderá impedir temporariamente a inativação completa da conta até que essas situações sejam resolvidas.

Os registros históricos poderão ser mantidos conforme as necessidades operacionais, legais e de segurança da plataforma.

## 37. LEI APLICÁVEL E FORO

Estes Termos de Uso são regidos pelas leis da República Federativa do Brasil, incluindo, quando aplicáveis, o Código de Defesa do Consumidor, o Marco Civil da Internet e a Lei Geral de Proteção de Dados.

Fica eleito o foro do domicílio do usuário para resolver eventuais questões decorrentes destes termos, quando se tratar de relação de consumo.

## 38. DISPOSIÇÕES FINAIS

Estes Termos de Uso estabelecem as principais regras para utilização do Conserta Já.

O usuário declara estar ciente de que a plataforma funciona como ambiente de integração entre Clientes e Profissionais e que os serviços são executados diretamente pelos prestadores, que respondem por eles.

Ao utilizar o Conserta Já, o usuário compromete-se a agir de maneira responsável, fornecer informações verdadeiras e respeitar os demais participantes da plataforma.

Caso alguma disposição destes Termos seja considerada inválida ou inaplicável, as demais disposições permanecerão válidas naquilo que não for afetado.
''';

  /// Conteúdo do documento (reutilizado nos pop-ups do cadastro).
  static String get conteudo => _conteudo;

  @override
  Widget build(BuildContext context) {
    return DocumentoLegalPage(
      titulo: 'Termos de Uso',
      conteudo: _conteudo,
      icone: Icons.gavel_rounded,
      secaoInicial: secaoInicial,
      resumoTitulo: 'O essencial em 30 segundos',
      resumo: const [
        'O ConsertaJá é uma **ponte** entre você e o profissional: nós não executamos os serviços.',
        'A **qualidade** e a garantia do serviço são do profissional. A **escolha** dele é sua: confira avaliações, histórico e converse pelo chat antes.',
        'O pagamento fica **retido** e só é liberado ao profissional depois que o serviço é concluído.',
        '**Reembolso** só quando o serviço não é concluído, e não por insatisfação com o resultado.',
      ],
      ajudaTela: 'Estes são os termos de uso do ConsertaJá.',
      ajudaConteudo: const [
        'Use a busca no topo para achar um assunto, como "reembolso".',
        'Toque numa seção para abrir ou fechar.',
      ],
    );
  }
}
